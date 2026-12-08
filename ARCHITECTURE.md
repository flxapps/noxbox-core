# Architecture

Noxbox has no server. Each device runs the app, and the app talks to storage
the user rents: an S3 bucket, a folder on a WebDAV server, a Dropbox app
folder. Everything a device writes there is encrypted on the device first.
Devices find each other's changes by reading the same objects, so the storage
is the only thing they share.

This document describes what is in storage, how it is encrypted, how devices
agree on the state of a library, and how a shared link works. Names in
backticks are the identifiers in the code. All encryption, key derivation and
signing is libsodium, through `package:sodium` in Dart and libsodium.js in the
link page; nothing in this repository implements a primitive of its own.

## Keys

Every symmetric key is 32 random bytes from libsodium's CSPRNG unless derived.
Wrapping a key means `crypto_secretbox_easy` (XSalsa20-Poly1305) under the
wrapping key with a random 24-byte nonce, stored as JSON `{"n": <b64 nonce>,
"c": <b64 ciphertext>}` (`Wrapped`, `KeyWrap`).

| Key | Made from | Kept as |
|---|---|---|
| master key | random, once per library | raw in each device's platform keychain; in storage only wrapped, in `keys/bundle.v1` |
| key encryption key | Argon2id (`crypto_pwhash`, argon2id13) of the passphrase with a 16-byte salt | never stored |
| recovery key | random, shown once as 24 BIP39 words | wrapped by the master key in the bundle; it wraps the master key in turn |
| identity key pair | X25519 `crypto_box_keypair` | public half plain in the bundle, private half wrapped by the master key. Reserved; nothing uses it yet |
| op-log key | `crypto_kdf_derive_from_key(master, 1, "obsc_ops")` | derived on unlock |
| index key | `crypto_kdf_derive_from_key(master, 2, "obsc_mlx")` | derived per use |
| database key | `crypto_kdf_derive_from_key(master, 3, "obsc_sql")` | derived on unlock; the raw SQLCipher key of the device's local index |
| fingerprint key | `crypto_kdf_derive_from_key(index key, 1, "obsc_dfp")` | derived per use |
| collection key | random, one per album, folder or import source | wrapped by the master key inside the `collectionCreated` op |
| file key | random, one per file | wrapped by the collection key of every collection the file is in, inside `fileAdded` and `fileAddedToCollection` |
| device signing key | Ed25519 from a random 32-byte seed, one per device | seed in that device's keychain, public key in its device record |
| link key | random, one per shared link | in the link's URL fragment, or wrapped under the link's password |

The signing key is deliberately not derived from the master key. A removed
device still holds the master key, so anything derived from it would let that
device sign as any other.

### The key bundle

`keys/bundle.v1` is plain JSON (`KeyBundleV1`) and holds nothing usable without
the passphrase or the recovery key:

```
{v: 1, libraryId, createdAtMs, generation?,
 kdf: {alg, opsLimit, memLimit}, kdfSalt, masterKeyByKek,
 kdfLow?, kdfSaltLow?, masterKeyByKekLow?,
 masterKeyByRecoveryKey, recoveryKeyByMasterKey,
 identityPublicKey, identityPrivateKeyByMasterKey}
```

New libraries use 3 passes over 256 MiB (`KdfParams.standard`). Every bundle
also carries a second wrap of the master key at 4 passes over 64 MiB
(`KdfParams.lowMemory`) with its own salt, for devices that cannot allocate
256 MiB. A device that cannot allocate the standard parameters when it creates
a library writes the 64 MiB parameters as the primary wrap and no second one.
Either way the 64 MiB wrap is what a guess at the passphrase costs an attacker
who has the bundle.

The bundle is written with `If-None-Match: *`, so joining a bucket that already
holds a library can never overwrite it. `generation` goes up with every
passphrase change; a device does not adopt a bundle lower than the highest it
has seen, because an old bundle put back would make an old passphrase work
again. Parsing rejects keys, nonces and salts of the wrong length and Argon2id
limits outside 1 to 16 passes and 8 KiB to 1 GiB, so a hostile bundle cannot
make a device try to allocate terabytes.

## Object formats

### Sealed blobs

Thumbnails, metadata, op batches, snapshots, device records and every other
small object are `BlobCrypto` blobs:

```
[0x01 version][24-byte nonce][XChaCha20-Poly1305-IETF ciphertext + 16-byte tag]
```

The additional data is the object's bucket key, for example
`files/<fileId>/thumb_s`, so a blob moved to another key does not open.

### Originals

Originals are written as `fileEncVersion` 2 (`ChunkedFileCrypto`):

```
header (24 bytes, plaintext):
  "OBF2" | version u8 = 2 | chunkSizeLog2 u8 | flags u8 (bit 0 = padded) | 0 u8 | noncePrefix (16 bytes)
then one XChaCha20-Poly1305-IETF chunk after another, under the file key:
  nonce = noncePrefix || index u32 LE || chunkFlags u32 LE
  ad    = header      || index u32 LE || chunkFlags u32 LE
```

Chunks hold 1 MiB of plaintext. `chunkFlags` bit 0 marks the final chunk,
which ends in zero padding and a 4-byte padding length, so the plaintext total
is a multiple of 64 KiB as far as the chunk size allows. Binding index and
final flag into nonce and additional data means a chunk that is missing,
reordered, duplicated, falsely final or taken from another file fails
authentication. Each chunk authenticates on its own, so a reader can fetch and
open only the chunks a range covers; that is how video plays while it loads.

`fileEncVersion` 1 (`StreamCrypto`) is `crypto_secretstream_xchacha20poly1305`
under the file key with 1 MiB chunks and no padding. Nothing writes it any
more, and it stays readable. Files are never re-encrypted to change format;
the version travels in the `fileAdded` op and picks the decryptor.

### Signed objects

Op batches, device records, snapshot objects and removal notices are signed
JSON (`SignedJson`) before they are sealed. The signature is the last member,
written as the fixed suffix `,"sig":"<88 base64 characters>"}`, a detached
Ed25519 signature over

```
"noxbox-sig-1\n" + <bucket key of the object> + "\n" + <the JSON without the sig member, byte for byte>
```

Nothing is canonicalised: a reader cuts the suffix off, closes the brace,
verifies those bytes and parses only them. The bucket key in the message ties
a signature to its slot, so a batch cannot be replayed as another seq or
another device's, and a record cannot pass for another device's.

### Content hash and fingerprint

Each file's metadata holds the BLAKE2b-256 of its plaintext as hex
(`ContentHash`); devices use it to skip what the library already has. When a
file is deleted for good, the library keeps only a fingerprint: BLAKE2b-128 of
that hex string keyed with the fingerprint key (`ContentFingerprint`). It lets
a device leave the same photo out of its next camera-roll scan without the op
log holding the hash. Without the master key a fingerprint cannot be matched
against a guessed photo.

## What is in storage

Ids (`fileId`, `collectionId`, `deviceId`, `libraryId`) are random UUIDs.
Object names carry no file names, dates or sizes. No object has user metadata
or a content type other than `application/octet-stream`, except the link page.

| Key | Holds | Sealed with |
|---|---|---|
| `keys/bundle.v1` | the key bundle | plain JSON of wrapped keys |
| `keys/home.v1` | where the library lives now, after it moved to another store | index key |
| `devices/<deviceId>` | device record v2: `{v, name, platform, createdMs, lastSeenMs, signKey, signedFromSeq, signedSince, appVersion?}`, signed | op-log key |
| `devices/heads/<deviceId>` | `{v: 1, seq}`, the device's newest batch; a hint that saves listings | op-log key |
| `devices/revoked/<removed>/<remover>` | a removal notice, signed | op-log key |
| `ops/<deviceId>/<seq>` | one op batch; seq is 12 zero-padded digits | op-log key |
| `snapshots/<hlc>~<writer>/manifest` and `/<n>` | snapshot v2: a manifest and chunks of at most 5,000 rows, signed | op-log key |
| `snapshots/<hlc>[~<writer>]` | snapshot v1 in one object; read, never written | op-log key |
| `files/<fileId>/original` | the file | file key, as above |
| `files/<fileId>/thumb_s`, `thumb_l` | JPEG previews, longest edge 320 and 1600 px | file key |
| `files/<fileId>/meta` | `{v, fileKeyByMasterKey, metaSealed}`: enough to recover a file from storage alone; sync never reads it | op-log key |
| `thumbs/packs/<id>`, `thumbs/index/<id>` | `thumb_s` blobs of a period concatenated unchanged, and an index of offsets, so a new device fetches thousands of previews in a few requests | packs: nothing new; index: index key |
| `ml/<model>/<version>/…` | what on-device search found: faces, text in photos, image embeddings | index key |
| `links/viewer.html`, `links/viewer-sw.js`, `links/viewer-<v>.html` | the link page and its service worker | public, plain |
| `links/<linkId>/manifest`, `lock`, `<name>` | one shared link | link key; public |
| `inbox/<linkId>/<32 hex>` | a photo someone added through a link | the link's own key pair |
| `_mirror/lease`, `_mirror/moves` | which device runs a mirror pass or a move job, while it runs | plain `{v, holder, expiresMs}` |
| `probe/…` | short-lived objects of a capability probe | plain, random |

`links/` is the only prefix anything may ever be public under. Every store
refuses a public ACL or an upload form for any other key (`checkPublicKey`),
whoever asks.

### File metadata

A file's metadata is JSON, schema version 1, sealed under the file key with the
additional data `files/<fileId>/meta`. It travels inside the `fileAdded` and
`fileMetaUpdated` ops, not as an object of its own. It holds the file name,
type, size, content hash, dimensions, duration, capture time and time zone and
where that time came from, place, camera and exposure, caption, tags, rating,
rotation and non-destructive edits. Keys a build does not know are kept when
it writes the metadata back, and a build never writes over metadata of a
higher version than it knows.

## Op log and sync

### Batches

A device never writes into another device's prefix, so no object has two
writers. Changes are ops, applied locally the moment they happen and queued in
an outbox. A push groups the outbox into batches of at most 200 ops or
512 KiB and writes each as the next `ops/<self>/<seq>` with `If-None-Match`:

```
{"v": 2, "deviceId", "seq", "createdMs", "ops": [{"t": "<type>", "h": "<hlc>", ...}], "sig": "..."}
```

`v` 1 batches have no signature and stay readable. When a write finds its seq
taken, the device lists its own prefix to find its real last seq (a reinstall
with the same device id) and tries again. It then rewrites its head.

### Hybrid logical clock

Every op carries a hybrid logical clock timestamp packed as
`<wall ms, 14 digits>-<counter, 4 hex>-<deviceId>`, so comparing the strings
compares the timestamps (`Hlc`). A device stamps its own ops with `tick()` and
calls `observe()` for every op it applies, so its next op sorts after
everything it has seen. Parsing accepts only that exact form.

### Op types

| `t` | What it changes |
|---|---|
| `fileAdded` | a new file with its sealed metadata, the wrapped file key, the format versions and the object sizes |
| `fileMetaUpdated` | the whole sealed metadata |
| `filePrivateUpdated` | favorite, archived, hidden, each its own field |
| `fileTrashed`, `fileRestored` | the trash state, with the time it was trashed |
| `fileDeleted` | a tombstone; the deleting device removes `files/<fileId>/*` |
| `collectionCreated`, `collectionRenamed`, `collectionDeleted`, `collectionMoved`, `collectionCoverSet` | an album, folder or import source: its wrapped key, sealed name, parent and cover |
| `fileAddedToCollection`, `fileRemovedFromCollection` | membership, with the file key wrapped for that collection |
| `librarySettingUpdated` | one library-wide setting, a string key and a string value |
| `personCreated`, `personRenamed`, `personMerged`, `personHidden`, `personCoverSet`, `faceAssigned`, `faceUnassigned` | people found by face recognition; names sealed under the index key |
| `fileStored`, `fileLeaving`, `collectionPlacementSet`, `filePlacementSet` | which store holds which original, and where the rules want it |
| `deletedContentSet` | the fingerprint of content deleted for good |
| `deviceRevoked` | a device removed from the library |

### Conflict rules

Every mutable field keeps the HLC of its last write. An op changes a field only
when its HLC sorts after the stored one (`Replicator`). Applying an op twice
changes nothing, and ops from different devices may arrive in any order and
end in the same state on every device. Trash state, favorite and each
membership are fields of their own, so two devices editing different things
never overwrite each other.

- `fileDeleted` and `collectionDeleted` are tombstones and win over every
  other op. A deleted collection's files stay in the library.
- An op that arrives before the op that creates its row makes a skeleton row
  that the creating op fills in. A `fileAdded` whose collection key is not
  known yet waits sealed and is opened once the `collectionCreated` arrives.
- A cover counts only while its file or face still belongs; otherwise a
  default shows. Loops of moved collections and of merged people resolve
  the same way on every device.
- Op types a build does not know are kept verbatim and written into its
  snapshots, so an older device passes newer ops on. An unknown field of a
  known type is dropped, which is why a new field may only be added to an
  existing type when losing it is harmless; anything else gets a new type.

### A sync round

`SyncEngine.pull()`:

1. List `devices/`: the records, the heads and the removal notices. A device
   whose head has not changed since its log was last read cleanly is skipped.
   Every 9 minutes, and after a round with an error, the round lists every
   device's log anyway.
2. On an empty local index, load the newest snapshot: the greatest HLC, and
   among several writers at that HLC the one that covers the most. A v2
   snapshot goes in chunk by chunk with its progress recorded, so a killed
   load continues where it stopped. A snapshot with a missing or unreadable
   chunk is passed over for an older one.
3. For every device, its own included, list `ops/<id>/` after the last applied
   key, then fetch, verify, open and apply each batch in order, saving the
   cursor with each batch.
4. Write a snapshot when one is due, and let the janitor collect old batches.

### Snapshots and the janitor

A snapshot is every row of the replicated state plus each device's cursor. It
is due after 500 ops since the last one or 5 % of the library's file count,
whichever is larger, or after 50 once the newest snapshot is a week old; one
device writes at most one a day. Chunks go up first, the manifest last, and
the snapshots at the two newest HLCs stay while older ones are deleted.
Snapshots are a cache: a device that cannot read one replays the logs instead.

The janitor deletes op batches that both kept snapshots cover and that are at
least 90 days old. The device running it must itself have applied everything
the older snapshot covers, so a device that is behind cannot vouch for ops it
has not seen.

`checkHistory()` reads the library as a new device would and writes nothing.
`writeBack()` repairs storage that lost history: it puts this device's own
batches back where they are missing and writes a full snapshot. It deletes
nothing.

### The trash

Files in the trash are deleted for good after the library's retention, the
setting `trash.retentionDays` (7, 14, 30, 60 or 90; anything else reads as 30).
Each device decides from its own clock, and a wrong clock is the risk, so
`TrashPurgePolicy` refuses to purge when the local clock is more than a day off
the storage provider's `Date` header, or, without that, more than a day off
the newest timestamp another device wrote. A device far ahead cannot empty the
trash of the others.

## Devices

Each device makes its signing key on its first sync round and publishes the
public half in its signed record. Other devices pin the key the first time
they see it, together with the first seq it signed. From then on:

| Pinned key | Batch | Outcome |
|---|---|---|
| none | unsigned | applied |
| none | signed | the record is read to pin a key; without one the device waits for the next round |
| yes | unsigned, below the first signed seq | applied: written before the key existed |
| yes | unsigned, from the first signed seq on | refused |
| yes | signed and verifies | applied |
| yes | signed and does not verify | refused |

A record with another key than the pinned one, or none after a pin, is
refused. A refused batch is never applied and the cursor moves past it. A
snapshot is passed over when its signature fails, when it is unsigned and its
writer already had a key, or when its writer was removed.

**Removing a device.** A `deviceRevoked` op names the device and the last seq
of its log the remover had applied; the remover also writes a signed notice
under `devices/revoked/`, which every device reads before any log. The removed
device's log applies up to that seq and no further, whatever its timestamps
say, and its later records and snapshots are ignored. If two devices remove
each other before either sees the other's removal, both stay removed. Nothing
already applied is taken back. A device that joins after a removal is shown
on the other devices until someone confirms it.

## Several stores

A library can live on more than one store (`ObjectStore`): S3, WebDAV, a
Dropbox app folder, and a OneDrive app folder, whose client is in this
repository too. Each implementation maps the same keys onto its own namespace,
so nothing above `ObjectStore` knows the kind, and each says what it can do
(`StoreCapabilities`: conditional writes, multipart, streaming, size limits)
and how much room it has.

- One library store is the home: every device reads and writes the op log
  there. Other library stores are kept equal to it by `MirrorEngine`; photo
  stores hold originals only.
- Rules per album, folder or selection say where originals should be
  (`collectionPlacementSet`, `filePlacementSet`); `fileStored` records where
  they are, last writer wins per file and store. A device opens an original
  from a store that has it and falls back to the others.
- `MoveEngine`, one device at a time under a lease, copies an original where
  it is wanted, reads the copy back and checks it against the recorded size
  and hash, then records it. A copy where it is no longer wanted waits 7 days
  (`fileLeaving`), and goes only after a wanted copy was read back in the same
  run. The last copy never goes.
- The store list is a set of library settings sealed under the index key, with
  each store's address and credentials, so a new device needs the sign-in to
  the home and the passphrase, and nothing else.

## Shared links

A link shows an album or a selection to anyone with the URL, in a browser,
without an account. It never re-encrypts a file: it copies the encrypted
objects and hands out their file keys, wrapped for that link alone.

### The URL

```
<public base of the bucket>/links/viewer.html#<linkId>.<linkKey>
<public base of the bucket>/links/viewer.html#<linkId>.p.<salt>       with a password
```

`linkId` is 128 random bits as hex, `linkKey` 32 random bytes and the salt 16,
both base64url. The fragment never reaches a server. The page fetches
`./<linkId>/…` relative to itself, so page and data share an origin and no
other server is involved. Links made by early versions point at
`links/viewer-<v>.html`; those pages forward to `viewer.html` with the
fragment.

### What a link holds

| Object | What it is |
|---|---|
| `links/<linkId>/manifest` | `BlobCrypto` under the link key, ad = its key: `{v: 1, title, createdMs, expiresMs?, originals, details?, sections, items, add?}`. Each item names its objects and carries its file key wrapped under the link key (`k`), the format version, kind, type, size, dimensions, the file name, capture time and caption, rotation and edits, and, when the link shows details, camera, exposure and the name of the town |
| `links/<linkId>/<name>` | a copy of `thumb_s`, `thumb_l` or the original, ciphertext unchanged. `<name>` is a BLAKE2b of `<fileId>/<slot>` keyed with the link's name key, 32 hex characters |
| `links/<linkId>/lock` | with a password only: `{v, alg, ops, mem, n, c}`, the link key wrapped under Argon2id of the password and the fragment's salt, 3 passes over 64 MiB (`kLinkLockKdf`) |

A copy opens with its file key and its original additional data,
`files/<fileId>/thumb_s` and so on. The link key opens the manifest and the
file keys in it, and nothing else in the library: nothing in the key hierarchy
derives from it or wraps it. Previews are the default; originals go in only
when asked, and they carry their EXIF, location included. Hidden and trashed
files and files from the Files area never go in. No coordinates, device, path,
tag or person is in a manifest.

The link's settings, keys included, are a library setting sealed under the
index key, so every device of the library can list, change and withdraw it.
`LinkEngine` keeps a link true to its album after each sync that changed
something: it copies what is new, rewrites the manifest with `If-Match`,
deletes what left and sweeps objects no manifest names.

**Withdrawing** deletes `manifest` and `lock` first, which ends the link at
once, then everything else under its prefix. Any device finishes a withdrawal
it sees. An expired link is withdrawn the same way, by whichever device
notices, and the page refuses it by the manifest's date as well. Adding a
password gives the link a new key, so the old URL stops opening; removing one
puts the key back into the URL and deletes `lock`.

### Public access

How a bucket can serve the page is found by a probe at the first share
(`LinkAccessProber`), with small objects it removes afterwards: whether objects
are already public, else whether a per-object `public-read` ACL works, else a
bucket policy granting `s3:GetObject` on `links/*`, statement id
`ObscuraPublicLinks`, written only after the user agrees and with existing
statements kept. The probe then checks that the page comes back as HTML, that
an anonymous listing is refused and that an object outside `links/` is not
readable. Virtual-hosted addresses are tried first so the page gets an origin
of its own. Links need an S3 bucket; WebDAV, Dropbox and OneDrive cannot serve
them.

### The page

`tool/link_viewer` is the source; `dart tool/link_viewer/build.dart` puts it
together into `assets/link_viewer/viewer.html`, one file with the CSS, the
scripts and libsodium.js 0.8.4 (sumo) inline, and the service worker
`viewer-sw.js`. The app uploads these two files byte for byte, so anyone can
compare what their bucket serves with this repository. The checksums of the
vendored libsodium.js are in `tool/link_viewer/vendor/.../SHA256SUMS`.

- The content security policy, set by meta tag, is `default-src 'none';
  script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval'; style-src
  'unsafe-inline'; img-src blob: data:; media-src blob: 'self'; connect-src
  'self'; worker-src blob: 'self'; base-uri 'none'; form-action 'none'`. The
  page sends no referrer and asks not to be indexed.
- Keys and decryption live in a worker made from a blob, or on the page when a
  browser refuses such a worker; the page gets names and bytes. Everything
  from a manifest goes into the page as text, never as markup, and object
  names that are not 32 hex characters are not fetched.
- The service worker answers range requests for a video from the v2 chunks
  the range touches, so a video plays while it loads. It never sends those
  requests to the network.
- After a correct password the link key stays in the tab's session storage, so
  a reload does not ask again.

### Adding photos through a link

A link can take photos from the people who have it. The link's settings then
hold an X25519 key pair of that link alone, and the manifest gains `add`: the
public key, the prefix `inbox/<linkId>/` (outside `links/`, so nothing there is
ever public) and an S3 POST policy the app signed. The policy allows uploads
under that prefix of 1 byte to 1 GiB, of type `application/octet-stream`, for 3
days or until the link ends; a pass renews it when less than 36 hours are left.
It grants no read, no listing and no overwrite of a name nobody can guess.

An upload is `inbox/<linkId>/<32 random hex>`:

```
"OBCI" | 0x01 | crypto_box_seal(fileKey, pk) (80 bytes)
  | crypto_secretstream_xchacha20poly1305 header (24 bytes), under fileKey
  | metadata message: UTF-8 JSON {v: 1, name, size, mime, lastModified, from, id}, padded with spaces to 4096 bytes
  | the file in messages of 1 MiB, the last tagged FINAL
```

Only the library's devices hold the secret key. The app reads every field as
coming from a stranger (`ContribOpener`): names are cleaned, the type is checked
against the bytes, and sizes are bounded. Nothing joins the library until
someone accepts it, except on a password-protected link set to add without
asking, which still takes at most 200 files or 2 GB a day.

## Threat model

**The storage provider**, and anyone else with the storage credentials but not
the passphrase, sees how many objects there are, how large each is (originals
padded to 64 KiB), when they are written and read, how many devices write, and
how much happens. It does not see a file name, a date, a place, a thumbnail, a
pixel, an album, a caption, a face or a person's name.

It can delete or corrupt objects, or hold some back so that a device sees an
older state of the library. It cannot make anything up: every object is
authenticated and bound to its key, so a corrupted one fails to open and never
shows something else. Deleting is an availability problem, and a second
store, or versioning at the provider, is the answer to it.

**The passphrase** is the only protection of the key bundle if storage leaks.
Argon2id makes each guess cost 64 MiB of memory and four passes; a weak
passphrase can still be guessed. The recovery key is 256 random bits.

**A device that holds the master key** is trusted with the library. Signing
limits what a device that was removed can still do: once the others have read
the removal, its writes no longer apply and it cannot sign as another device
whose key they pinned. It keeps what it already holds and, while the storage
still accepts its credentials, can read everything else and delete. Unsigned
history (batches before a device's first signed seq, snapshots from before a
writer had a key) can be forged by any holder of the master key.

**A shared link** shows its files, with their names, dates and captions, to
whoever has the URL, and nothing else of the library. Whoever has a
password-protected link can try passwords offline; Argon2id at 64 MiB slows
that and does not stop it. The page comes from the bucket, so a provider that
alters it could read what it decrypts for visitors from then on; that is the
same provider that stores the ciphertext, and it is more than it can do to the
library, whose devices never run a page. On a path-style address every bucket
of the provider shares the page's origin, and with it the session storage that
holds an unlocked link's key; the probe prefers virtual-hosted addresses for
that reason. A POST policy already handed out cannot be revoked before it
expires, so uploads can still arrive for up to 3 days after a link stops
taking photos; they are never opened.

**Out of scope**: code running as the user on an unlocked device, a compromised
operating system or keychain, and traffic analysis beyond what the provider
sees anyway.

## Versions

Every format carries a version, and readers keep reading old versions.

| Format | Where | Written | Also read |
|---|---|---|---|
| key bundle | `keys/bundle.v1`, `v` | 1 | |
| sealed blob | first byte | 1 | |
| original | `fileEncVersion` in `fileAdded` | 2 (chunked) | 1 (secretstream) |
| file metadata | `v` inside | 1 | |
| op batch | `v` | 2, signed | 1, unsigned |
| device record | `v` | 2, signed | unversioned, unsigned |
| removal notice | `v` | 1 | |
| snapshot | `v` | 2, manifest and chunks | 1, one object |
| link manifest, lock, settings | `v` | 1 | |
| link upload | version byte | 1 | |
| store record | `v` | 1 | |
| link page | `kLinkViewerVersion` | that constant | every earlier link's URL |
| local index | `LibraryDb.schemaVersion` | that constant | every earlier one, migrated |

New op types, new metadata keys and new optional fields do not change a
version; they are added so that older builds keep them or lose nothing that
matters. A version goes up only when old readers would misread the data. A
build that meets a version newer than it knows uses what it can (it skips a
newer snapshot and replays the logs), shows the rest as needing a newer app,
and never writes an older version over newer data.
