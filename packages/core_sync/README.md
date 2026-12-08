# core_sync

How the devices of a Noxbox library agree without a server. Each device writes
its changes as ops into a log of its own in storage and reads everyone else's;
a hybrid logical clock orders them and the last write wins per field. Pure Dart
on `drift` and SQLite (SQLCipher in the app).

- `SyncEngine`: one round is `pull()` then `push()`. Pull reads the other
  devices' logs, verifies and applies them, and writes a snapshot when one is
  due; push uploads the outbox. `checkHistory()` reads storage as a new device
  would, `writeBack()` repairs storage that lost history, `revokeDevice()`
  removes a device.
- `Op` and its subclasses, `OpBatch`: the op types and the batch format.
  Unknown op types are kept and passed on.
- `Hlc`, `HlcClock`: the clock and its packed, sortable form.
- `Replicator`: applies ops to the local index with per-field
  last-writer-wins. `OpWriter` emits local changes.
- `LibraryDb`: the local index (drift), with a migration step per schema
  version.
- `Janitor`: deletes op batches every kept snapshot already covers.
- `SignedJson`, `SyncSigning`, `RevocationState`: signed objects, the keys a
  device pins, and which removals hold.
- `TrashPurgePolicy`, `StorePlan`, `RuleTree`, `planRestore`: when the trash
  may be emptied, where originals should be, and how a library is written back
  to a folder.

The engine never sees a key. The app passes a `SyncCrypto` and a `SyncSigning`
built on `core_crypto`; tests use `PlainSyncCrypto` and `FakeSyncSigning` from
`package:core_sync/testing.dart`.

## Tests

```
dart pub get
dart test
```

Several devices share one `MemoryObjectStore` in the tests, which cover merge
order, gaps in a log, snapshots, signatures, removals and schema migrations.
The index encryption tests open real SQLCipher files, which the hook of
`package:sqlite3` downloads on the first run.
