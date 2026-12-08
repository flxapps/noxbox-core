# core_storage

Where a Noxbox library lives. One interface, `ObjectStore`, with keys like
`ops/<device>/<seq>`, lexicographic listing, ranged reads, conditional writes
and multipart uploads, and a client per kind of storage. Pure Dart on
`package:http`.

- `S3ObjectStore` with `S3Config`: SigV4 signing (`SigV4`), multipart uploads,
  `If-None-Match` and `If-Match` where the provider supports them, and a
  `probe()` that finds out which. `S3Presigner` and `S3PostPolicy` sign URLs
  and the upload form of a shared link.
- `WebDavObjectStore`, `DropboxObjectStore`, `OneDriveObjectStore`: the same
  keys mapped onto a folder, with OAuth 2 and PKCE for the two cloud drives
  (`OAuthSession`).
- `StoreCapabilities`: what a store can do, so callers ask instead of
  guessing per kind.
- `MirrorEngine`: keeps a second store equal to the first.
- `MoveEngine`: copies originals to the stores the library's rules name, reads
  each copy back, and removes a copy only after a wait and never the last one.
- `MemoryObjectStore`: an in-memory store for tests, held to the same
  contract.
- `checkPublicKey`: the rule that nothing outside `links/` is ever made public,
  which every store runs before it sends a public ACL.

## Tests

```
dart pub get
dart test
```

`test/object_store_contract.dart` is one contract every store runs against.
Against real servers it runs only when asked:

- `NOXBOX_MINIO=1`: a MinIO started on a free loopback port, from
  `/opt/homebrew/bin/minio` or `NOXBOX_MINIO_BIN`.
- `NOXBOX_WEBDAV=1`: Apache with mod_dav, from `/usr/sbin/httpd` or
  `NOXBOX_HTTPD_BIN`.
- `s3_live_test.dart`, `webdav_live_test.dart` and `cloud_live_test.dart` run
  against a bucket, server or account of your own; their first lines name the
  variables they need. `dart run tool/oauth_token.dart` gets a refresh token
  for Dropbox or OneDrive.
