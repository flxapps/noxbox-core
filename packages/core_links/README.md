# core_links

Shared links of a Noxbox library. A link copies the encrypted objects of an
album or a selection under `links/<id>/` and lists them in a manifest sealed
with a key that opens this link and nothing else. The page in
`tool/link_viewer` opens it in a browser. Pure Dart on `core_crypto` and
`core_storage`.

- `LinkFragment`, `LinkManifest`, `LinkItem`, `LinkConfig`: the URL fragment,
  the manifest and the link's own settings, with their versions.
- `LinkCrypto`: link keys, the object names, the password lock (Argon2id at
  64 MiB) and the sealing of manifests and file keys.
- `LinkEngine`: keeps a link's objects true to its album, and withdraws it.
- `LinkAccessProber` and `LinkChecker`: find out how a bucket can serve the
  page publicly and check, without credentials, that a link opens.
- `ContribOpener`: reads a photo a visitor added through a link, every field
  treated as coming from a stranger.

## Tests

```
dart pub get
dart test
```

`links_test.dart` and `contrib_test.dart` check the formats against vectors
written by the libsodium.js the page carries. `links_live_test.dart` runs a
link end to end against a real bucket; its first lines name the variables it
needs.
