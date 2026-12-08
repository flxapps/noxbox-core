# Noxbox core

[Noxbox](https://flx.es/noxbox/) is a photo library for Android and macOS that
keeps everything end-to-end encrypted in storage you rent: an S3 bucket, a
folder on a WebDAV server, a Dropbox app folder. There is no Noxbox server and
no account. Your devices encrypt each photo before it leaves them and sync
with each other through the encrypted files alone.

This repository is the part of Noxbox that decides what your storage provider,
or anyone else who gets into your storage, can learn: the cryptography, the
storage clients, the sync, and the page a shared link opens. The app around it
is not open source. This part is, so that anyone can check what happens to
their photos without having to take my word for it.

Release 0.9.1, from 2026-12-08.

## What is here

- `packages/core_crypto`: the key hierarchy, the passphrase and the 24-word
  recovery key, sealed blobs and file encryption, content hashes, device
  signing keys. Everything goes through libsodium.
- `packages/core_storage`: one `ObjectStore` interface with clients for S3
  (SigV4, multipart, conditional writes), WebDAV, Dropbox and OneDrive, and
  the engines that mirror a library to a second store and move originals
  between stores.
- `packages/core_sync`: the op log every device writes, hybrid logical clocks,
  last-writer-wins merging, snapshots, device signatures and removal, and the
  local index on SQLite.
- `packages/core_links`: shared links. The link format, the copies a link
  keeps in the bucket, the probe that finds out how a bucket can serve a page,
  and the reader for photos that visitors add.
- `tool/link_viewer`: the source of the page a shared link opens, and the
  script that builds it. `assets/link_viewer` holds the built page, byte for
  byte what the app uploads, so the page your bucket serves can be compared
  with it.
- `ARCHITECTURE.md`: keys, object formats, the bucket layout, sync and its
  conflict rules, shared links, and the threat model.

## What your storage provider can see

How many objects there are and how large each is, when they are written and
read, and how many devices write. Not a file name, a date, a place, a
thumbnail, a pixel, an album, a caption or a face. Someone with your storage
credentials but not your passphrase can delete your library; they cannot read
it. A shared link shows the photos in it to whoever has the link, and nothing
else of the library. The threat model in `ARCHITECTURE.md` says it exactly,
including what it does not cover.

Files and every sealed object use XChaCha20-Poly1305, and keys are wrapped
with `crypto_secretbox`. The key that opens a library comes from Argon2id over
your passphrase, or from the recovery key. Apart from your storage, the app
talks to the license server for Noxbox Pro, which holds purchase records and
nothing of your library, and downloads the model for search by what is in a
photo from Hugging Face once, if you turn that search on. It has no analytics
and no crash reporting.

## Building and running the tests

Each package is plain Dart (SDK 3.13 or newer) and tests on its own:

```
cd packages/core_crypto
dart pub get
dart test
```

The same works in `core_storage`, `core_sync` and `core_links`.

- `package:sodium` compiles libsodium from the source it ships with, in a
  build hook that `dart test` runs. That needs a C compiler and `make` (the
  Xcode command line tools on macOS, `build-essential` on Debian and Ubuntu),
  and it fails when the path of your checkout contains a space. The tests also
  load a system libsodium when one is installed; `LIBSODIUM_PATH` points them
  at a particular one.
- `core_sync` keeps its local index in SQLCipher. Its first `dart test`
  downloads a SQLCipher build through the hook of `package:sqlite3`.
- The contract tests of `core_storage` against real servers are skipped unless
  you set `NOXBOX_MINIO=1` (MinIO from `/opt/homebrew/bin/minio` or
  `NOXBOX_MINIO_BIN`) or `NOXBOX_WEBDAV=1` (Apache with mod_dav from
  `/usr/sbin/httpd` or `NOXBOX_HTTPD_BIN`). Each starts its own server on a
  free loopback port and stops it afterwards. The tests against a real bucket,
  WebDAV server, Dropbox or OneDrive name the variables they need in their
  first lines and are skipped without them.

To rebuild the link page and check that it matches the one in
`assets/link_viewer`:

```
dart tool/link_viewer/build.dart
git diff --exit-code assets/link_viewer
```

To compare it with what your bucket serves, fetch `links/viewer.html` from
your bucket's public address and compare its SHA-256 with that of
`assets/link_viewer/viewer.html`.

## Versions

This repository gets one commit per release of the app, made from that
release's code and tagged with the app's version number. The code is developed
in the app's repository, so there is no history in between. `CHANGELOG.md`
says what changed here from one release to the next.

Issues are the place for questions and bug reports. Since every commit here is
a release snapshot, a pull request cannot be merged as it stands; a change that
lands goes through the app's repository and shows up here with the next
release.

## Licence

GNU Affero General Public License 3.0, see `LICENSE`. libsodium.js in `tool/link_viewer/vendor` keeps its own ISC licence.

## Security

Please report security problems privately, as `SECURITY.md` describes, and not
in an issue.
