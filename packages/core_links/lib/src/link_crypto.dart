import 'dart:convert';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:sodium/sodium_sumo.dart';

import 'link_format.dart';

/// Argon2id for a link's password, set so a phone browser bears it: 3 passes over
/// 64 MiB. Anyone with the link can try passwords offline, which this slows and
/// does not stop.
const KdfParams kLinkLockKdf = KdfParams(
  alg: KdfParams.argon2id13,
  opsLimit: 3,
  memLimit: 64 * 1024 * 1024,
);

/// Everything a link seals. No new primitives: AEAD blobs as `BlobCrypto` writes
/// them, keys wrapped as `KeyWrap` wraps them, Argon2id as the bundle uses it.
class LinkCrypto {
  LinkCrypto(this.sodium);

  final Sodium sodium;

  Uint8List randomKey() => sodium.randombytes.buf(Keys.keyBytes);

  /// A new link id: 128 random bits.
  String newLinkId() => _hex(sodium.randombytes.buf(16));

  Uint8List newSalt() => sodium.randombytes.buf(16);

  static String _hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  T _withKey<T>(Uint8List bytes, T Function(SecureKey key) use) {
    final key = Keys.fromBytes(sodium, bytes);
    try {
      return use(key);
    } finally {
      key.dispose();
    }
  }

  /// A file's object name in a link, keyed so it says nothing without the name
  /// key, and fixed, so two devices copying the same file land on the same
  /// object and a purge can name it without reading the manifest.
  String objectName(Uint8List nameKey, String fileId, LinkSlot slot) =>
      _withKey(
        nameKey,
        (key) => _hashName(sodium, key, _nameInput(fileId, slot)),
      );

  /// [objectName] for each of [slots], in order, under one key. Each hash still
  /// costs tens of microseconds in native buffers, which for an album of
  /// thousands holds the calling isolate for seconds, so more than a few are
  /// worked out on a worker isolate.
  Future<List<String>> objectNames(
    Uint8List nameKey,
    List<(String, LinkSlot)> slots,
  ) {
    final inputs = [
      for (final (fileId, slot) in slots) _nameInput(fileId, slot),
    ];
    final s = sodium;
    if (inputs.length <= _namesInline) {
      return Future.sync(() => _hashNames(s, nameKey, inputs));
    }
    return s.runIsolated((_, _) => _hashNames(s, nameKey, inputs));
  }

  static const _namesInline = 64;

  static String _nameInput(String fileId, LinkSlot slot) =>
      '$fileId/${slot.objectName}';

  static List<String> _hashNames(
    Sodium sodium,
    Uint8List nameKey,
    List<String> inputs,
  ) {
    final key = Keys.fromBytes(sodium, nameKey);
    try {
      return [for (final input in inputs) _hashName(sodium, key, input)];
    } finally {
      key.dispose();
    }
  }

  static String _hashName(Sodium sodium, SecureKey key, String input) => _hex(
    sodium.crypto.genericHash(
      message: Uint8List.fromList(utf8.encode(input)),
      outLen: 16,
      key: key,
    ),
  );

  Wrapped wrapFileKey(SecureKey fileKey, Uint8List linkKey) =>
      _withKey(linkKey, (key) => KeyWrap.wrap(sodium, fileKey, key));

  /// Moves every wrap in [wrapped] from one link key to another, in order, on
  /// a worker isolate with each link key in guarded memory once.
  Future<List<Wrapped>> rewrapAll(
    List<Wrapped> wrapped,
    Uint8List fromKey,
    Uint8List toKey,
  ) {
    final s = sodium;
    return s.runIsolated(
      (_, _) => [
        // Copies, since what sodium returns lives in native memory that is
        // freed when this isolate ends.
        for (final w in LinkCrypto(s)._rewrapAll(wrapped, fromKey, toKey))
          Wrapped(
            nonce: Uint8List.fromList(w.nonce),
            ciphertext: Uint8List.fromList(w.ciphertext),
          ),
      ],
    );
  }

  List<Wrapped> _rewrapAll(
    List<Wrapped> wrapped,
    Uint8List fromKey,
    Uint8List toKey,
  ) => _withKey(
    fromKey,
    (from) => _withKey(
      toKey,
      (to) => [for (final w in wrapped) _rewrap(w, from, to)],
    ),
  );

  Wrapped _rewrap(Wrapped wrapped, SecureKey from, SecureKey to) {
    final fileKey = KeyWrap.unwrap(sodium, wrapped, from);
    try {
      return KeyWrap.wrap(sodium, fileKey, to);
    } finally {
      fileKey.dispose();
    }
  }

  Uint8List sealManifest(String json, Uint8List linkKey, String linkId) =>
      _withKey(
        linkKey,
        (key) => BlobCrypto.seal(
          sodium,
          Uint8List.fromList(utf8.encode(json)),
          key,
          ad: linkManifestKey(linkId),
        ),
      );

  /// Throws [CryptoFailure] when [linkKey] is not the key it was sealed under.
  String openManifest(Uint8List sealed, Uint8List linkKey, String linkId) =>
      _withKey(
        linkKey,
        (key) => utf8.decode(
          BlobCrypto.open(sodium, sealed, key, ad: linkManifestKey(linkId)),
        ),
      );

  /// The document at `links/<id>/lock`: plain JSON holding the Argon2id cost and
  /// the link key wrapped under what the password and the URL's salt derive.
  /// Slow by design; callers run it off the UI.
  Uint8List sealLock(
    Uint8List linkKey,
    String password,
    Uint8List salt, {
    KdfParams params = kLinkLockKdf,
  }) {
    final wrapping = _derive(password, salt, params);
    try {
      final wrapped = _withKey(
        linkKey,
        (key) => KeyWrap.wrap(sodium, key, wrapping),
      );
      return Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'v': kLinkLockVersion,
            'alg': params.alg,
            'ops': params.opsLimit,
            'mem': params.memLimit,
            ...wrapped.toJson(),
          }),
        ),
      );
    } finally {
      wrapping.dispose();
    }
  }

  /// The link key, or [CryptoFailure] for a wrong password.
  Uint8List openLock(Uint8List lock, String password, Uint8List salt) {
    final j = jsonDecode(utf8.decode(lock)) as Map<String, dynamic>;
    final params = KdfParams.fromJson({
      'alg': j['alg'],
      'opsLimit': j['ops'],
      'memLimit': j['mem'],
    });
    final wrapping = _derive(password, salt, params);
    try {
      final key = KeyWrap.unwrap(sodium, Wrapped.fromJson(j), wrapping);
      try {
        return Keys.export(key);
      } finally {
        key.dispose();
      }
    } finally {
      wrapping.dispose();
    }
  }

  SecureKey _derive(String password, Uint8List salt, KdfParams params) {
    final s = sodium;
    if (s is! SodiumSumo) {
      throw const CryptoFailure('link passwords need the sumo build');
    }
    return s.crypto.pwhash.callStr(
      outLen: Keys.keyBytes,
      password: password,
      salt: salt,
      opsLimit: params.opsLimit,
      memLimit: params.memLimit,
      alg: CryptoPwhashAlgorithm.argon2id13,
    );
  }
}
