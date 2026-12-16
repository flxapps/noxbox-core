# Changelog

One entry per release of Noxbox that changed something in this repository. The
version is the app's.

## 0.9.2

- `core_links`: Include the coordinates (`coords`), a switch beside the
  details, off unless asked. With it on, the manifest carries each photo's
  latitude and longitude, both or neither.
- The link page, version 18: photos saved from a link keep their date, camera
  and exposure as EXIF, and their coordinates only with that switch. The open
  button on the password screen is centred.
- `core_sync`: the pair roles `fixed` and `fixFull` for a photo with its blur
  fixed and the full-strength fix kept beside it, and the upload kind `fix`.
  A restore leaves the full-strength fix out.

## 0.9.1

The first public release of the Noxbox core.

- `core_crypto`: a library's keys, from a random master key wrapped under
  Argon2id of the passphrase and under a 24-word recovery key, down to one key
  per album and per file. Originals in independently authenticated chunks of
  1 MiB, padded to 64 KiB, so a range can be read without the rest. Ed25519
  signing keys per device.
- `core_storage`: S3, WebDAV, Dropbox and OneDrive behind one interface, with
  conditional writes where the provider has them, resumable multipart uploads,
  and the engines that mirror a library and move originals between stores
  only after reading the copy back.
- `core_sync`: an op log per device with hybrid logical clocks and
  last-writer-wins per field, signed batches, snapshots for new devices, a
  janitor for old batches, and removal of a device by the others.
- `core_links`: shared links that copy ciphertext and wrap each file key for
  the link alone, optional passwords, and photos visitors add, sealed to a key
  pair of the link.
- The link page, version 16: one static file served from the user's bucket,
  which decrypts in the browser and plays videos while they load.
