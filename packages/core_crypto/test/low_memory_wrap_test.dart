import 'dart:convert';

import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

/// Primary params heavier than [lowKdf], so the bundle gets both wraps.
const primaryKdf = KdfParams(
  alg: KdfParams.argon2id13,
  opsLimit: 1,
  memLimit: 16 * 1024 * 1024,
);

/// Low-memory params for these tests, at libsodium's minimum cost.
const lowKdf = cheapKdf;

void main() {
  late LibrarySetup setup;
  late LibrarySetup constrained;

  setUp(() {
    setup = LibrarySetup(sodium, lowMemoryParams: lowKdf);
    constrained = LibrarySetup(
      sodium,
      lowMemoryParams: lowKdf,
      memLimitCeiling: 12 * 1024 * 1024,
    );
  });

  test(
    'low-memory wrap round trips and unlocks a constrained device',
    () async {
      final created = await setup.create('correct horse', params: primaryKdf);
      final masterKey = Keys.export(created.keys.masterKey);
      created.keys.dispose();
      final bundle = created.bundle;
      expect(bundle.hasLowMemoryWrap, isTrue);
      expect(bundle.kdf, primaryKdf);
      expect(bundle.kdfLow, lowKdf);
      expect(bundle.kdfSaltLow, hasLength(16));
      expect(bundle.kdfSaltLow, isNot(equals(bundle.kdfSalt)));

      final json = bundle.toJson();
      expect(
        json.keys,
        containsAll(['kdfLow', 'kdfSaltLow', 'masterKeyByKekLow']),
      );
      final decoded = KeyBundleV1.decode(bundle.encode());
      expect(decoded.toJson(), equals(json));

      final onPrimary = await setup.unlockWithPassphrase(
        decoded,
        'correct horse',
      );
      expect(Keys.export(onPrimary.masterKey), masterKey);
      onPrimary.dispose();

      final onLow = await constrained.unlockWithPassphrase(
        decoded,
        'correct horse',
      );
      expect(Keys.export(onLow.masterKey), masterKey);
      onLow.dispose();

      await expectLater(
        constrained.unlockWithPassphrase(decoded, 'correct horse '),
        throwsA(isA<WrongPassphrase>()),
      );
    },
  );

  test(
    'a passphrase change replaces both wraps and drops the old one',
    () async {
      final created = await setup.create('one', params: primaryKdf);
      final masterKey = Keys.export(created.keys.masterKey);

      final changed = await setup.changePassphraseAsync(
        created.bundle,
        created.keys,
        'two',
        params: primaryKdf,
      );
      expect(changed.hasLowMemoryWrap, isTrue);
      expect(
        changed.masterKeyByKekLow!.toJson(),
        isNot(equals(created.bundle.masterKeyByKekLow!.toJson())),
      );
      expect(changed.kdfSaltLow, isNot(equals(created.bundle.kdfSaltLow)));
      final viaLow = await constrained.unlockWithPassphrase(changed, 'two');
      expect(Keys.export(viaLow.masterKey), masterKey);
      viaLow.dispose();
      await expectLater(
        constrained.unlockWithPassphrase(changed, 'one'),
        throwsA(isA<WrongPassphrase>()),
      );

      final changedAgain = await setup.changePassphraseAsync(
        changed,
        created.keys,
        'three',
        params: primaryKdf,
      );
      final viaLowAgain = await constrained.unlockWithPassphrase(
        KeyBundleV1.decode(changedAgain.encode()),
        'three',
      );
      expect(Keys.export(viaLowAgain.masterKey), masterKey);
      viaLowAgain.dispose();

      // Primary params no heavier than the low ones: a single wrap.
      final single = await setup.changePassphraseAsync(
        changedAgain,
        created.keys,
        'four',
        params: lowKdf,
      );
      expect(single.hasLowMemoryWrap, isFalse);
      expect(single.toJson().keys, isNot(contains('kdfLow')));
      created.keys.dispose();
    },
  );

  test('older bundle without the low fields decodes and unlocks', () async {
    final created = await setup.create('pw', params: primaryKdf);
    final masterKey = Keys.export(created.keys.masterKey);
    created.keys.dispose();
    final legacy = created.bundle.toJson()
      ..remove('kdfLow')
      ..remove('kdfSaltLow')
      ..remove('masterKeyByKekLow');

    final decoded = KeyBundleV1.decode(utf8.encode(jsonEncode(legacy)));
    expect(decoded.hasLowMemoryWrap, isFalse);
    expect(decoded.toJson(), equals(legacy));
    final unlocked = await setup.unlockWithPassphrase(decoded, 'pw');
    expect(Keys.export(unlocked.masterKey), masterKey);
    unlocked.dispose();

    await expectLater(
      constrained.unlockWithPassphrase(decoded, 'pw'),
      throwsA(
        isA<KdfMemoryUnavailable>().having(
          (e) => e.message,
          'message without parameters',
          isNot(matches(RegExp(r'\d'))),
        ),
      ),
    );
  });

  test(
    'out-of-range KDF params and a partial low wrap fail at decode',
    () async {
      final created = await setup.create('pw', params: primaryKdf);
      created.keys.dispose();
      final good = created.bundle.toJson();

      Map<String, dynamic> withKdf(String field, Map<String, Object> kdf) =>
          Map<String, dynamic>.of(good)..[field] = kdf;
      Map<String, Object> kdf({int ops = 1, int mem = 8 * 1024 * 1024}) => {
        'alg': KdfParams.argon2id13,
        'opsLimit': ops,
        'memLimit': mem,
      };

      final rejected = <Map<String, dynamic>>[
        withKdf('kdf', kdf(ops: 0)),
        withKdf('kdf', kdf(ops: KdfParams.opsLimitMax + 1)),
        withKdf('kdf', kdf(mem: KdfParams.memLimitMin - 1)),
        withKdf('kdf', kdf(mem: KdfParams.memLimitMax + 1)),
        // Values libsodium itself would accept: a terabyte that no phone can
        // allocate, and a pass count that pins an isolate for hours.
        withKdf('kdf', kdf(mem: 1024 * 1024 * 1024 * 1024)),
        withKdf('kdf', kdf(ops: 1000000)),
        withKdf('kdfLow', kdf(ops: 0)),
        withKdf('kdfLow', kdf(ops: 17)),
        withKdf('kdfLow', kdf(mem: KdfParams.memLimitMax + 1)),
        withKdf('kdfLow', kdf(mem: 1024 * 1024 * 1024 + 1)),
        Map<String, dynamic>.of(good)..remove('kdfSaltLow'),
        Map<String, dynamic>.of(good)..remove('masterKeyByKekLow'),
      ];
      for (final json in rejected) {
        expect(
          () => KeyBundleV1.decode(utf8.encode(jsonEncode(json))),
          throwsA(
            isA<CryptoFailure>().having(
              (e) => e,
              'not a passphrase error',
              isNot(isA<WrongPassphrase>()),
            ),
          ),
        );
      }

      // The documented bounds themselves are accepted: 16 passes, 1 GiB.
      expect(KdfParams.opsLimitMax, 16);
      expect(KdfParams.memLimitMax, 1024 * 1024 * 1024);
      expect(
        KeyBundleV1.fromJson(withKdf('kdf', kdf(ops: KdfParams.opsLimitMax)))
            .kdf
            .opsLimit,
        KdfParams.opsLimitMax,
      );
      expect(
        KeyBundleV1.fromJson(withKdf('kdf', kdf(mem: KdfParams.memLimitMax)))
            .kdf
            .memLimit,
        KdfParams.memLimitMax,
      );
      expect(
        KeyBundleV1.fromJson(withKdf('kdf', kdf(mem: KdfParams.memLimitMin)))
            .kdf
            .memLimit,
        KdfParams.memLimitMin,
      );
    },
  );
}
