import 'package:meta/meta.dart';

import 'errors.dart';
import 'json_util.dart';

/// Argon2id parameters used to derive the key encryption key from the
/// passphrase. The parameters a bundle was created with travel inside the
/// bundle so every device derives the same key.
@immutable
class KdfParams {
  const KdfParams({
    required this.alg,
    required this.opsLimit,
    required this.memLimit,
  });

  /// Parses params from a bundle. Limits outside [opsLimitMin]..[opsLimitMax]
  /// and [memLimitMin]..[memLimitMax] are rejected here, so a corrupt or
  /// hostile bundle fails at decode and never reaches the allocator. The
  /// floors are libsodium's; the ceilings are this app's, far below what
  /// libsodium accepts, because the bundle is remote input and a derivation
  /// that needs terabytes or billions of passes would pin or kill the device
  /// before any error surfaced.
  factory KdfParams.fromJson(Map<String, dynamic> json) {
    final params = KdfParams(
      alg: readField<String>(json, 'alg'),
      opsLimit: readField<int>(json, 'opsLimit'),
      memLimit: readField<int>(json, 'memLimit'),
    );
    if (!params.inRange) {
      throw const CryptoFailure('key derivation parameters out of range');
    }
    return params;
  }

  /// The only algorithm identifier understood by key format v1.
  static const argon2id13 = 'argon2id13';

  /// `crypto_pwhash_argon2id_OPSLIMIT_MIN`.
  static const opsLimitMin = 1;

  /// Most passes a bundle may ask for. Libsodium allows up to 2^32 - 1; the
  /// strongest recommended interactive setting is 4, so 16 leaves room for
  /// a deliberately slow bundle without letting one pin an isolate for
  /// hours.
  static const opsLimitMax = 16;

  /// `crypto_pwhash_argon2id_MEMLIMIT_MIN`, in bytes.
  static const memLimitMin = 8192;

  /// Most memory a bundle may ask for, in bytes: 1 GiB. Libsodium allows 4 TB
  /// on 64-bit platforms; anything past a gibibyte cannot be allocated on a
  /// phone and only serves to force every device onto the low-memory wrap.
  static const memLimitMax = 1024 * 1024 * 1024;

  /// Default for new bundles: 3 passes over 256 MiB.
  static const standard = KdfParams(
    alg: argon2id13,
    opsLimit: 3,
    memLimit: 256 * 1024 * 1024,
  );

  /// Parameters of the secondary wrap written next to the standard one, and
  /// of the fallback when the standard derivation cannot allocate its
  /// memory: 4 passes over 64 MiB.
  static const lowMemory = KdfParams(
    alg: argon2id13,
    opsLimit: 4,
    memLimit: 64 * 1024 * 1024,
  );

  final String alg;
  final int opsLimit;

  /// Memory limit in bytes.
  final int memLimit;

  /// Whether both limits lie within the range [fromJson] accepts. Says
  /// nothing about [alg].
  bool get inRange =>
      opsLimit >= opsLimitMin &&
      opsLimit <= opsLimitMax &&
      memLimit >= memLimitMin &&
      memLimit <= memLimitMax;

  Map<String, dynamic> toJson() => {
    'alg': alg,
    'opsLimit': opsLimit,
    'memLimit': memLimit,
  };

  @override
  bool operator ==(Object other) =>
      other is KdfParams &&
      other.alg == alg &&
      other.opsLimit == opsLimit &&
      other.memLimit == memLimit;

  @override
  int get hashCode => Object.hash(alg, opsLimit, memLimit);

  @override
  String toString() =>
      'KdfParams($alg, ops $opsLimit, mem ${memLimit >> 20} MiB)';
}
