part of 'sync_engine.dart';

/// This device was removed from the library: it no longer removes others,
/// and its batches would not be applied anywhere.
class DeviceRemoved implements Exception {
  const DeviceRemoved();

  @override
  String toString() => 'DeviceRemoved';
}

/// The bucket or the local index says this device id signs with another key
/// than the one in the keychain. Pushing would only write batches every other
/// device refuses, so it stops; signing out and joining again gives the
/// device a new id and key.
class SigningKeyChanged implements Exception {
  const SigningKeyChanged();

  @override
  String toString() => 'SigningKeyChanged';
}

/// A signed batch whose device has published no key yet. Its log waits.
class _Unverified implements Exception {
  const _Unverified();
}

/// A snapshot object that fails the signature rules; a loader passes it over.
class _SnapshotRefused implements Exception {
  const _SnapshotRefused();
}

enum _Verdict { accept, refuse, wait }

/// A pinned key with the two bounds below which a device wrote unsigned.
class _Pin {
  const _Pin(this.key, this.signedFrom, this.signedSince);

  final Uint8List key;
  final int? signedFrom;
  final String? signedSince;
}

/// Who signed what, who is removed, and what that means for each log.
///
/// Every device has an Ed25519 key (`SyncSigning`). It signs its batches from
/// `signedFromSeq` on, its device record, its snapshot objects and the notices
/// of its removals ([SignedJson]). Other devices pin the key the first time
/// they see it and refuse a record, a batch or a snapshot object that does
/// not verify against it. A device that never published a key is read as
/// before.
///
/// A removal is a `deviceRevoked` op in the remover's log plus a notice under
/// `devices/revoked/<removed>/<remover>`, which every round reads before any
/// log. What still applies of the removed device's log is decided by
/// [RevocationState]: up to the last seq a remover had applied, never by time,
/// since the removed device can stamp any time it likes.
extension SyncEngineDeviceTrust on SyncEngine {
  static const _signedBatchVersion = 2;
  static const _recordVersion = 2;
  static const _noticeVersion = 1;

  // ---- revocations -------------------------------------------------------

  /// Which removals hold, from every one this device has read.
  Future<RevocationState> revocations() async =>
      _revocations ??= revocationStateOf(await db.allRevocations());

  void _forgetRevocations() => _revocations = null;

  /// Removes [target] for good. Everything this device has applied of its log
  /// stays; from the next round on no device applies more, and none takes its
  /// device record again.
  ///
  /// Writes the op through [writer], then the notice, then pushes. Throws
  /// [DeviceRemoved] when this device was removed itself, [ArgumentError] for
  /// this device's own id.
  Future<DeviceRevoked?> revokeDevice(OpWriter writer, String target) =>
      _exclusive(() async {
        if (target == deviceId || target.isEmpty) {
          throw ArgumentError.value(target, 'target', 'not another device');
        }
        await _ensureIdentity();
        if (signing != null) await _prepareSigning();
        final state = await revocations();
        if (state.isRevoked(deviceId)) throw const DeviceRemoved();
        if (state.valid.any((r) => r.target == target && r.by == deviceId)) {
          return null;
        }
        final cursor = await db.cursorFor(target);
        final seen = cursor == null ? 0 : OpBatch.parseKey(cursor)?.seq ?? 0;
        final pin = await _pinOf(target);
        final op = await writer.emit(
          DeviceRevoked(
            Hlc.placeholder,
            deviceId: target,
            seenSeq: seen,
            targetKey: pin == null ? null : base64Encode(pin.key),
            targetSignedFrom: pin?.signedFrom,
          ),
        ) as DeviceRevoked;
        _forgetRevocations();
        await db.kvDelete('${SyncEngine.kvNewDevicePrefix}$target');
        try {
          await _writeNotice(op);
        } on StoreException {
          // Written again by the next round, which looks for it.
        }
        await _push();
        return op;
      });

  /// Writes this device's notice of [op] under `devices/revoked/`.
  Future<void> _writeNotice(DeviceRevoked op) async {
    final signer = _signer;
    if (signer == null) return;
    final key = SyncEngine.noticeKeyOf(op.deviceId, deviceId);
    final body = SignedJson.sign(
      {
        'v': _noticeVersion,
        'deviceId': op.deviceId,
        'by': deviceId,
        'hlc': op.hlc.pack(),
        'seenSeq': op.seenSeq,
        'targetKey': ?op.targetKey,
        'targetSignedFrom': ?op.targetSignedFrom,
        'createdMs': _nowMs(),
      },
      key,
      signer,
    );
    await store.put(key, crypto.sealLog(body, ad: key));
  }

  /// Reads the notices the listing shows that changed since this process
  /// last read them. A notice counts only with a signature from its remover's
  /// pinned key, and only while its remover is not removed itself.
  Future<void> _readNotices(Map<String, String> listed) async {
    if (signing == null) return;
    for (final e in listed.entries) {
      if (_seenNotices[e.key] == e.value) continue;
      try {
        if (await _readNotice(e.key)) _seenNotices[e.key] = e.value;
      } on StoreException {
        // Read again next round.
      } on Exception {
        _seenNotices[e.key] = e.value;
      }
    }
  }

  /// False when the notice could not be judged yet, because its author has
  /// no key pinned here; the next round reads it again.
  Future<bool> _readNotice(String name) async {
    final cut = name.indexOf('/');
    if (cut <= 0 || cut == name.length - 1) return true;
    final target = name.substring(0, cut);
    final by = name.substring(cut + 1);
    if (by == target) return true;
    final key = SyncEngine.noticeKeyOf(target, by);
    final plain = crypto.openLog(await store.get(key), ad: key);
    final split = SignedJson.split(plain);
    if (split == null) return true;
    final json = SignedJson.decode(split.body);
    final hlc = json['hlc'];
    final seen = json['seenSeq'];
    if (json['deviceId'] != target || json['by'] != by) return true;
    if (hlc is! String || Hlc.tryParse(hlc) == null || seen is! num) {
      return true;
    }
    await _ensurePinned(by);
    final pin = await _pinOf(by);
    if (pin == null) return false;
    if (!signing!.verify(
      SignedJson.message(key, split.body),
      split.signature,
      pin.key,
    )) {
      return true;
    }
    final targetKey = json['targetKey'];
    final signedFrom = json['targetSignedFrom'];
    if (await db.putRevocation(
      targetId: target,
      revokerId: by,
      hlc: hlc,
      seenSeq: seen.toInt(),
      targetKey: targetKey is String ? targetKey : null,
      targetSignedFrom: signedFrom is num ? signedFrom.toInt() : null,
    )) {
      _forgetRevocations();
    }
    return true;
  }

  /// Writes the notice of each removal this device made that holds and that
  /// the listing no longer shows, which a device with the bucket's keys can
  /// delete.
  Future<void> _reassertNotices(Set<String> listed) async {
    if (_signer == null) return;
    final state = await revocations();
    for (final r in state.valid) {
      if (r.by != deviceId) continue;
      if (listed.contains('${r.target}/$deviceId')) continue;
      final h = Hlc.tryParse(r.hlc);
      if (h == null) continue;
      try {
        await _writeNotice(
          DeviceRevoked(
            h,
            deviceId: r.target,
            seenSeq: r.seenSeq,
            targetKey: r.targetKey,
            targetSignedFrom: r.targetSignedFrom,
          ),
        );
      } on StoreException {
        return;
      }
    }
  }

  /// Reads what [id] wrote after what still applies of its log, once per
  /// batch, for one thing only: removals it made there. A removal written
  /// beyond its author's own cutoff does not hold (see [RevocationState]),
  /// except where two devices removed each other, and every device has to
  /// have read both to agree on that. Nothing else of these batches applies
  /// and the cursor does not move.
  Future<void> _scanBeyond(String id, int cutoff) async {
    final kvKey = '${SyncEngine.kvRevokedScanPrefix}$id';
    final scanned = await db.kvGetInt(kvKey, fallback: cutoff);
    final from = scanned > cutoff ? scanned : cutoff;
    await for (final o in store.listAll(
      prefix: '${SyncEngine.opsPrefix}$id/',
      startAfter: from > 0 ? OpBatch.keyFor(id, from) : null,
    )) {
      final parsed = OpBatch.parseKey(o.key);
      if (parsed == null || parsed.deviceId != id) continue;
      if (parsed.seq <= from) continue;
      try {
        final plain = crypto.openLog(await store.get(o.key), ad: o.key);
        final (verdict, batch) = await _verifyBatch(
          id,
          parsed.seq,
          o.key,
          plain,
        );
        if (verdict == _Verdict.wait) return;
        if (verdict == _Verdict.accept) {
          for (final op in batch!.ops) {
            if (op is! DeviceRevoked) continue;
            if (await replicator.recordRevocation(
              op,
              by: id,
              batchSeq: parsed.seq,
            )) {
              _forgetRevocations();
            }
          }
        }
      } on StoreException {
        return;
      } on FormatException {
        // A batch that does not parse holds no removal.
      } on Exception {
        // Nor does one that does not open.
      }
      await db.kvSet(kvKey, '${parsed.seq}');
    }
  }

  /// Keeps in `kv` that this device had applied [id]'s log up to [applied]
  /// before it learned that only [cutoff] of it holds. Nothing is taken back.
  Future<void> _noteAppliedBeyond(String id, int applied, int cutoff) async {
    final key = '${SyncEngine.kvRevokedBeyondPrefix}$id';
    if (await db.kvGet(key) != null) return;
    await db.kvSet(key, '$cutoff:$applied');
  }

  /// Rows for devices this one hears of for the first time, and the notice
  /// of a device that joined after a removal, once this device's first round
  /// is behind it.
  Future<void> _noteNewDevices(Set<String> ids, int now) async {
    final known = {for (final d in await db.allDevices()) d.id};
    final fresh = [
      for (final id in ids)
        if (!known.contains(id) && id != deviceId) id,
    ];
    if (fresh.isEmpty) return;
    final baseline = await db.kvGet(SyncEngine.kvDevicesBaseline);
    final afterRemoval =
        baseline != null && (await revocations()).valid.isNotEmpty;
    for (final id in fresh) {
      await db.noteDeviceSeen(id, now);
      if (afterRemoval) {
        await db.kvSet('${SyncEngine.kvNewDevicePrefix}$id', '$now');
      }
    }
  }

  /// [_noteAppliedBeyond] for every removed device whose cursor here lies past
  /// what holds of its log.
  Future<void> _noteAllAppliedBeyond() async {
    final state = await revocations();
    for (final e in state.cutoffs.entries) {
      if (e.key == deviceId) continue;
      final cursor = await db.cursorFor(e.key);
      final seq = cursor == null ? 0 : OpBatch.parseKey(cursor)?.seq ?? 0;
      if (seq > e.value) await _noteAppliedBeyond(e.key, seq, e.value);
    }
  }

  // ---- this device's key -------------------------------------------------

  /// Loads this device's key and publishes it once, before anything signed
  /// goes up.
  Future<void> _prepareSigning() async {
    final s = signing;
    if (s == null) return;
    _signer ??= await s.signer();
    await _publishKey();
  }

  /// Pins this device's own key and writes the record that carries it, with
  /// the first seq it signs: one above anything under its prefix, so batches
  /// written before it had a key stay readable everywhere.
  Future<void> _publishKey() async {
    final signer = _signer!;
    final mine = base64Encode(signer.publicKey);
    if (await db.kvGet(SyncEngine.kvPublishedSignKey) == mine) return;
    final row = await db.deviceById(deviceId);
    final pinned = row?.signKey;
    if (pinned != null && pinned.isNotEmpty && pinned != mine) {
      throw const SigningKeyChanged();
    }
    final recordKey = '${SyncEngine.devicesPrefix}$deviceId';
    try {
      final plain = crypto.openLog(await store.get(recordKey), ad: recordKey);
      final split = SignedJson.split(plain);
      if (split != null) {
        final published = SignedJson.decode(split.body)['signKey'];
        if (published is String && published != mine) {
          throw const SigningKeyChanged();
        }
      }
    } on ObjectNotFound {
      // First record of this id.
    } on SigningKeyChanged {
      rethrow;
    } on StoreException {
      rethrow;
    } on Exception {
      // A record this device cannot read is replaced by its own.
    }
    final last = await _trueLastOwnSeq(await _lastOwnSeq());
    await db.pinDeviceKey(
      deviceId,
      signKey: mine,
      signedFromSeq: row?.signedFromSeq ?? last + 1,
      signedSince:
          row?.signedSince ?? await db.kvGet(KvKeys.newestAppliedHlc) ?? '',
    );
    _pins.remove(deviceId);
    await _writeRecord(
      name: row?.name ?? '',
      platform: row?.platform ?? '',
      createdMs: row?.createdMs,
    );
    await db.kvSet(SyncEngine.kvPublishedSignKey, mine);
  }

  /// Writes `devices/<self>`: signed once this device has a key.
  Future<void> _writeRecord({
    required String name,
    required String platform,
    int? createdMs,
  }) async {
    final key = '${SyncEngine.devicesPrefix}$deviceId';
    final now = _nowMs();
    final created = createdMs != null && createdMs > 0 ? createdMs : now;
    final version = await _appVersionOrNull();
    final signer = _signer;
    final Uint8List plain;
    if (signer == null) {
      plain = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'name': name,
            'platform': platform,
            'createdMs': created,
            'lastSeenMs': now,
            'appVersion': ?version,
          }),
        ),
      );
    } else {
      final pin = await _pinOf(deviceId);
      plain = SignedJson.sign(
        {
          'v': _recordVersion,
          'name': name,
          'platform': platform,
          'createdMs': created,
          'lastSeenMs': now,
          'signKey': base64Encode(signer.publicKey),
          'signedFromSeq': ?pin?.signedFrom,
          'signedSince': ?pin?.signedSince,
          'appVersion': ?version,
        },
        key,
        signer,
      );
    }
    await store.put(key, crypto.sealLog(plain, ad: key));
    await db.updateDeviceRecord(
      id: deviceId,
      name: name,
      platform: platform,
      createdMs: created,
      lastSeenMs: now,
      isSelf: true,
    );
  }

  /// What [SyncEngine.appVersion] answers. The record is written without the
  /// field rather than not at all when it cannot say.
  Future<int?> _appVersionOrNull() async {
    final read = appVersion;
    if (read == null) return null;
    try {
      return await read();
    } on Object {
      return null;
    }
  }

  /// [batch] as it goes into the bucket: signed from this device's first
  /// signed seq on, as before below it.
  Future<Uint8List> _encodeBatch(OpBatch batch) async {
    if (signing != null && _signer == null) await _prepareSigning();
    final signer = _signer;
    final from = signer == null ? null : (await _pinOf(deviceId))?.signedFrom;
    if (signer == null || from == null || batch.seq < from) {
      return Uint8List.fromList(utf8.encode(jsonEncode(batch.toJson())));
    }
    final signed = OpBatch(
      v: _signedBatchVersion,
      deviceId: batch.deviceId,
      seq: batch.seq,
      createdMs: batch.createdMs,
      ops: batch.ops,
    );
    return SignedJson.sign(signed.toJson(), batch.key, signer);
  }

  // ---- other devices' keys and records -------------------------------------

  Future<_Pin?> _pinOf(String id) async {
    if (_pins.containsKey(id)) return _pins[id];
    final row = await db.deviceById(id);
    final k = row?.signKey;
    _Pin? pin;
    if (k != null && k.isNotEmpty) {
      try {
        pin = _Pin(base64Decode(k), row!.signedFromSeq, row.signedSince);
      } on FormatException {
        pin = null;
      }
    }
    return _pins[id] = pin;
  }

  /// Pins [id]'s key if it has none yet: the one its removal names when it
  /// was removed, else the one in its record, read now.
  Future<void> _ensurePinned(String id) async {
    if (await _pinOf(id) != null) return;
    final state = await revocations();
    final named = state.targetKeys[id];
    if (named != null) {
      await db.pinDeviceKey(
        id,
        signKey: named.key,
        signedFromSeq: named.signedFrom,
      );
      _pins.remove(id);
      return;
    }
    if (state.isRevoked(id) || id == deviceId) return;
    try {
      await _readDeviceRecord(id);
    } on StoreException {
      // No record: the device stays unpinned.
    } on Exception {
      // A record that does not open pins nothing.
    }
  }

  /// Reads `devices/<id>` into the device row. With signing on, a record
  /// whose key differs from the pinned one, whose signature fails, or that is
  /// unsigned after a key was pinned is left out and counted; the first
  /// signed record pins its key. A removed device's record is never taken
  /// again.
  Future<void> _readDeviceRecord(String id) async {
    final key = '${SyncEngine.devicesPrefix}$id';
    final sealed = await store.get(key);
    final plain = crypto.openLog(sealed, ad: key);
    final split = SignedJson.split(plain);
    final json = SignedJson.decode(split?.body ?? plain);
    final s = signing;
    if (s != null && id != deviceId) {
      if ((await revocations()).isRevoked(id)) return;
      final pin = await _pinOf(id);
      if (split == null) {
        if (pin != null) return _refuseRecord(id);
      } else {
        final claimed = json['signKey'];
        Uint8List? pk;
        if (claimed is String) {
          try {
            pk = base64Decode(claimed);
          } on FormatException {
            pk = null;
          }
        }
        if (pk == null ||
            !s.verify(
              SignedJson.message(key, split.body),
              split.signature,
              pk,
            )) {
          return _refuseRecord(id);
        }
        if (pin != null && !_sameBytes(pin.key, pk)) return _refuseRecord(id);
        if (pin == null) {
          final from = json['signedFromSeq'];
          final since = json['signedSince'];
          await db.pinDeviceKey(
            id,
            signKey: claimed as String,
            signedFromSeq: from is num ? from.toInt() : null,
            signedSince: since is String ? since : null,
          );
          _pins.remove(id);
        }
      }
    }
    int intOf(Object? v) => v is num ? v.toInt() : 0;
    await db.updateDeviceRecord(
      id: id,
      name: json['name'] is String ? json['name'] as String : '',
      platform: json['platform'] is String ? json['platform'] as String : '',
      createdMs: intOf(json['createdMs']),
      lastSeenMs: intOf(json['lastSeenMs']),
      isSelf: id == deviceId,
    );
  }

  Future<void> _refuseRecord(String id) async {
    await db.noteDeviceSeen(id, _nowMs());
    await db.countRefusedRecord(id);
  }

  // ---- batches -----------------------------------------------------------

  /// What to do with the batch [plain] at seq [seq] of [id]'s log under
  /// [key]. A signed batch from a device without a pinned key waits for its
  /// record; an unsigned one from such a device is read as before. Once a key
  /// is pinned, a batch at or above the device's first signed seq has to
  /// verify against it.
  Future<(_Verdict, OpBatch?)> _verifyBatch(
    String id,
    int seq,
    String key,
    Uint8List plain,
  ) async {
    final split = SignedJson.split(plain);
    final batch = _decodeBatch(split?.body ?? plain);
    final s = signing;
    if (s == null) return (_Verdict.accept, batch);
    var pin = await _pinOf(id);
    if (pin == null && split != null) {
      await _ensurePinned(id);
      pin = await _pinOf(id);
    }
    if (pin == null) {
      return split == null ? (_Verdict.accept, batch) : (_Verdict.wait, null);
    }
    if (split == null) {
      final from = pin.signedFrom;
      return from != null && seq < from
          ? (_Verdict.accept, batch)
          : (_Verdict.refuse, null);
    }
    final ok = s.verify(
      SignedJson.message(key, split.body),
      split.signature,
      pin.key,
    );
    return ok ? (_Verdict.accept, batch) : (_Verdict.refuse, null);
  }

  // ---- snapshots ---------------------------------------------------------

  /// [plain] signed for [key] once this device has a key.
  Future<Uint8List> _signedSnapshotBytes(Uint8List plain, String key) async {
    final signer = _signer;
    if (signer == null) return plain;
    return SignedJson.attach(
      plain,
      signer.sign(SignedJson.message(key, plain)),
    );
  }

  /// The bytes of a snapshot object to decode, or [_SnapshotRefused]. A
  /// snapshot by a removed device is passed over; one by a device with a
  /// pinned key has to be signed by it, unless it is from before that key
  /// (its HLC at or below the key's `signedSince`).
  ///
  /// An unsigned snapshot is taken only until this device's first round is
  /// behind it. After that a snapshot can replace an index that holds
  /// something, and anyone with the library's key and a way to write the
  /// bucket could name an unsigned one the newest.
  Future<Uint8List> _checkedSnapshotBytes(
    SnapshotRef? ref,
    String key,
    Uint8List plain,
  ) async {
    final split = SignedJson.split(plain);
    final s = signing;
    if (s == null || ref == null) return split?.body ?? plain;
    final settled = await db.kvGet(SyncEngine.kvDevicesBaseline) != null;
    final writer = ref.writer;
    if (writer == null) {
      if (split != null || settled) throw const _SnapshotRefused();
      return plain;
    }
    if (writer != deviceId && (await revocations()).isRevoked(writer)) {
      throw const _SnapshotRefused();
    }
    await _ensurePinned(writer);
    final pin = await _pinOf(writer);
    if (pin == null) {
      if (split != null || settled) throw const _SnapshotRefused();
      return plain;
    }
    if (split == null) {
      final since = pin.signedSince;
      if (!settled &&
          since != null &&
          ref.hlc.pack().compareTo(since) <= 0) {
        return plain;
      }
      throw const _SnapshotRefused();
    }
    if (!s.verify(
      SignedJson.message(key, split.body),
      split.signature,
      pin.key,
    )) {
      throw const _SnapshotRefused();
    }
    return split.body;
  }

  static bool _sameBytes(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// [RevocationState] of the rows in `device_revocations`.
RevocationState revocationStateOf(Iterable<DeviceRevocationRow> rows) =>
    RevocationState.resolve([
      for (final r in rows)
        Revocation(
          target: r.targetId,
          by: r.revokerId,
          hlc: r.hlc,
          seenSeq: r.seenSeq,
          batchSeq: r.batchSeq,
          targetKey: r.targetKey,
          targetSignedFrom: r.targetSignedFrom,
        ),
    ]);
