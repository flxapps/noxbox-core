import 'dart:convert';
import 'dart:typed_data';

import 'package:bip39/bip39.dart' as bip39;
import 'package:core_crypto/core_crypto.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('the index key is the frozen derivation of the master key', () {
    // An index encrypted under this key cannot be opened with any other, so a
    // changed derivation would strand every index on every device.
    final masterKey = Keys.fromBytes(
      sodium,
      Uint8List(32)..fillRange(0, 32, 1),
    );
    addTearDown(masterKey.dispose);
    expect(
      base64Encode(LibrarySetup(sodium).deriveDatabaseKey(masterKey)),
      'MELqSz/BFRcWE1fBGgyuUy4aotsZ+EhQMDvTzpL+6so=',
    );
  });

  late LibrarySetup setup;

  setUp(() => setup = LibrarySetup(sodium));

  test('generation: absent reads as 0, a passphrase change raises it, a bad '
      'value is rejected', () async {
    final created = await setup.create('correct horse', params: cheapKdf);
    expect(created.bundle.generation, 1);

    final legacyJson = created.bundle.toJson()..remove('generation');
    final legacy = KeyBundleV1.fromJson(legacyJson);
    expect(legacy.generation, 0);
    expect(legacy.toJson().containsKey('generation'), isFalse);

    final next = await setup.changePassphraseAsync(
      legacy,
      created.keys,
      'battery staple',
      params: cheapKdf,
    );
    expect(KeyBundleV1.decode(next.encode()).generation, 1);

    final overOlder = await setup.changePassphraseAsync(
      legacy,
      created.keys,
      'battery staple',
      params: cheapKdf,
      seenGeneration: 7,
    );
    expect(overOlder.generation, 8);

    for (final bad in <Object>[-1, '3', 1.5]) {
      expect(
        () => KeyBundleV1.fromJson({...legacyJson, 'generation': bad}),
        throwsA(isA<CryptoFailure>()),
      );
    }
    created.keys.dispose();
  });

  test(
    'bundle round trip through encode, decode and every unlock path',
    () async {
      final created = await setup.create('correct horse', params: cheapKdf);
      final masterKey = Keys.export(created.keys.masterKey);
      final opLogKey = Keys.export(created.keys.opLogKey);
      final identityKey = Keys.export(created.keys.identityPrivateKey);

      final decoded = KeyBundleV1.decode(created.bundle.encode());
      expect(decoded.toJson(), equals(created.bundle.toJson()));
      expect(decoded.v, 1);
      expect(decoded.kdf, cheapKdf);
      expect(decoded.kdfSalt, hasLength(16));
      expect(
        decoded.libraryId,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );

      final byPass = await setup.unlockWithPassphrase(decoded, 'correct horse');
      expect(Keys.export(byPass.masterKey), masterKey);
      expect(Keys.export(byPass.opLogKey), opLogKey);
      expect(Keys.export(byPass.identityPrivateKey), identityKey);
      expect(byPass.identityPublicKey, created.keys.identityPublicKey);
      expect(byPass.libraryId, created.bundle.libraryId);

      await expectLater(
        setup.unlockWithPassphrase(decoded, 'correct horse '),
        throwsA(isA<WrongPassphrase>()),
      );

      expect(created.recoveryMnemonic.split(' '), hasLength(24));
      expect(setup.recoveryMnemonic(decoded, byPass), created.recoveryMnemonic);
      final byRecovery = await setup.unlockWithRecoveryKey(
        decoded,
        '  ${created.recoveryMnemonic.toUpperCase()}\n',
      );
      expect(Keys.export(byRecovery.masterKey), masterKey);
      expect(Keys.export(byRecovery.opLogKey), opLogKey);

      await expectLater(
        setup.unlockWithRecoveryKey(decoded, 'abandon abandon zebra'),
        throwsA(isA<InvalidRecoveryKey>()),
      );
      final words = created.recoveryMnemonic.split(' ');
      words[23] = words[23] == 'abandon' ? 'zoo' : 'abandon';
      await expectLater(
        setup.unlockWithRecoveryKey(decoded, words.join(' ')),
        throwsA(isA<InvalidRecoveryKey>()),
      );
      await expectLater(
        setup.unlockWithRecoveryKey(
          decoded,
          bip39.generateMnemonic(strength: 256),
        ),
        throwsA(isA<InvalidRecoveryKey>()),
      );

      final changed = await setup.changePassphraseAsync(
        decoded,
        byPass,
        'new passphrase',
        params: cheapKdf,
      );
      expect(
        changed.masterKeyByKek.toJson(),
        isNot(equals(decoded.masterKeyByKek.toJson())),
      );
      expect(changed.kdfSalt, isNot(equals(decoded.kdfSalt)));
      expect(
        changed.masterKeyByRecoveryKey.toJson(),
        decoded.masterKeyByRecoveryKey.toJson(),
      );
      expect(
        changed.recoveryKeyByMasterKey.toJson(),
        decoded.recoveryKeyByMasterKey.toJson(),
      );
      expect(
        changed.identityPrivateKeyByMasterKey.toJson(),
        decoded.identityPrivateKeyByMasterKey.toJson(),
      );
      expect(changed.libraryId, decoded.libraryId);
      final afterChange = await setup.unlockWithPassphrase(
        KeyBundleV1.decode(changed.encode()),
        'new passphrase',
      );
      expect(Keys.export(afterChange.masterKey), masterKey);
      await expectLater(
        setup.unlockWithPassphrase(changed, 'correct horse'),
        throwsA(isA<WrongPassphrase>()),
      );
      final changedAgain = await setup.changePassphraseAsync(
        changed,
        byPass,
        'third',
        params: cheapKdf,
      );
      final afterAgain = await setup.unlockWithPassphrase(
        changedAgain,
        'third',
      );
      expect(Keys.export(afterAgain.masterKey), masterKey);

      final fromStorage = setup.keysFromMasterKey(
        decoded,
        Keys.fromBytes(sodium, masterKey),
      );
      expect(Keys.export(fromStorage.opLogKey), opLogKey);
      expect(Keys.export(fromStorage.identityPrivateKey), identityKey);
      expect(
        () => setup.keysFromMasterKey(decoded, Keys.random(sodium)),
        throwsA(isA<CryptoFailure>()),
      );

      for (final k in [
        created.keys,
        byPass,
        byRecovery,
        afterChange,
        afterAgain,
        fromStorage,
      ]) {
        k.dispose();
      }
    },
  );

  test('keys disposed by a lock mid-change: the change completes, a later '
      'read throws rather than reaching freed memory', () async {
    // package:sodium does not check a freed SecureKey; a use of one ends the
    // process with SIGBUS instead of an error the worker could catch.
    final created = await setup.create('pw', params: cheapKdf);
    final masterKey = Keys.export(created.keys.masterKey);
    final change = setup.changePassphraseAsync(
      created.bundle,
      created.keys,
      'new',
      params: cheapKdf,
    );
    created.keys.dispose();
    final changed = await change;
    final unlocked = await setup.unlockWithPassphrase(changed, 'new');
    addTearDown(unlocked.dispose);
    expect(Keys.export(unlocked.masterKey), masterKey);
    expect(() => created.keys.masterKey, throwsA(isA<LibraryKeysDisposed>()));
    expect(() => created.keys.opLogKey, throwsA(isA<LibraryKeysDisposed>()));
  });

  test('bundle decode rejects unknown versions and malformed input', () async {
    final created = await setup.create('pw', params: cheapKdf);
    created.keys.dispose();
    final json = created.bundle.toJson()..['v'] = 2;
    expect(
      () => KeyBundleV1.decode(utf8.encode(jsonEncode(json))),
      throwsA(isA<CryptoFailure>()),
    );
    expect(
      () => KeyBundleV1.decode(Uint8List.fromList([0x7b, 0x22])),
      throwsA(isA<CryptoFailure>()),
    );
    expect(
      () => KeyBundleV1.decode(utf8.encode('[1,2]')),
      throwsA(isA<CryptoFailure>()),
    );
    final missing = created.bundle.toJson()..remove('kdfSalt');
    expect(() => KeyBundleV1.fromJson(missing), throwsA(isA<CryptoFailure>()));
  });

  test('KDF params are recorded in the bundle and reused on unlock', () async {
    const custom = KdfParams(
      alg: KdfParams.argon2id13,
      opsLimit: 2,
      memLimit: 16 * 1024 * 1024,
    );
    final created = await setup.create('pw', params: custom);
    final decoded = KeyBundleV1.decode(created.bundle.encode());
    expect(decoded.kdf, custom);
    expect(decoded.toJson()['kdf'], {
      'alg': 'argon2id13',
      'opsLimit': 2,
      'memLimit': 16 * 1024 * 1024,
    });

    final unlocked = await setup.unlockWithPassphrase(decoded, 'pw');
    expect(
      Keys.export(unlocked.masterKey),
      Keys.export(created.keys.masterKey),
    );

    const other = KdfParams(
      alg: KdfParams.argon2id13,
      opsLimit: 3,
      memLimit: 8 * 1024 * 1024,
    );
    final changed = await setup.changePassphraseAsync(
      decoded,
      unlocked,
      'pw2',
      params: other,
    );
    expect(changed.kdf, other);
    final again = await setup.unlockWithPassphrase(changed, 'pw2');
    expect(Keys.export(again.masterKey), Keys.export(created.keys.masterKey));

    created.keys.dispose();
    unlocked.dispose();
    again.dispose();
  });

  test('standard params: 3 passes over 256 MiB', () async {
    final created = await setup.create('standard strength');
    expect(created.bundle.kdf, anyOf(KdfParams.standard, KdfParams.lowMemory));
    final unlocked = await setup.unlockWithPassphrase(
      KeyBundleV1.decode(created.bundle.encode()),
      'standard strength',
    );
    expect(
      Keys.export(unlocked.masterKey),
      Keys.export(created.keys.masterKey),
    );
    created.keys.dispose();
    unlocked.dispose();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('KdfParams constants and JSON', () {
    expect(KdfParams.standard.opsLimit, 3);
    expect(KdfParams.standard.memLimit, 256 * 1024 * 1024);
    expect(KdfParams.lowMemory.opsLimit, 4);
    expect(KdfParams.lowMemory.memLimit, 64 * 1024 * 1024);
    expect(KdfParams.fromJson(KdfParams.standard.toJson()), KdfParams.standard);
    expect(
      () => KdfParams.fromJson({'alg': 'argon2id13', 'opsLimit': '3'}),
      throwsA(isA<CryptoFailure>()),
    );
  });
  test(
    'create rejects unsupported KDF params instead of silently falling back',
    () async {
      const otherAlg = KdfParams(
        alg: 'scrypt',
        opsLimit: 1,
        memLimit: 8 * 1024 * 1024,
      );
      await expectLater(
        setup.create('pw', params: otherAlg),
        throwsA(isA<CryptoFailure>()),
      );
      const outOfRange = KdfParams(
        alg: KdfParams.argon2id13,
        opsLimit: 0,
        memLimit: 1024,
      );
      await expectLater(
        setup.create('pw', params: outOfRange),
        throwsA(isA<CryptoFailure>()),
      );
      final created = await setup.create('pw', params: cheapKdf);
      final unlocked = await setup.unlockWithPassphrase(created.bundle, 'pw');
      await expectLater(
        setup.changePassphraseAsync(
          created.bundle,
          unlocked,
          'pw2',
          params: otherAlg,
        ),
        throwsA(isA<CryptoFailure>()),
      );
      await expectLater(
        setup.changePassphraseAsync(
          created.bundle,
          unlocked,
          'pw2',
          params: outOfRange,
        ),
        throwsA(isA<CryptoFailure>()),
      );
      created.keys.dispose();
      unlocked.dispose();
    },
  );

  test(
    'malformed wrapped key fails at decode, not as a wrong passphrase',
    () async {
      final created = await setup.create('pw', params: cheapKdf);
      created.keys.dispose();
      final good = created.bundle.toJson();

      Map<String, dynamic> withField(String key, Object? value) =>
          Map<String, dynamic>.of(good)..[key] = value;
      Map<String, dynamic> wrappedWith({int nonce = 24, int cipher = 48}) => {
        'n': base64Encode(Uint8List(nonce)),
        'c': base64Encode(Uint8List(cipher)),
      };

      final broken = <Map<String, dynamic>>[
        withField('masterKeyByKek', wrappedWith(nonce: 23)),
        withField('masterKeyByKek', wrappedWith(cipher: 47)),
        withField('masterKeyByKek', wrappedWith(cipher: 0)),
        withField('masterKeyByRecoveryKey', wrappedWith(nonce: 0)),
        withField('recoveryKeyByMasterKey', wrappedWith(cipher: 49)),
        withField('identityPrivateKeyByMasterKey', wrappedWith(nonce: 25)),
        withField('kdfSalt', base64Encode(Uint8List(15))),
        withField('identityPublicKey', base64Encode(Uint8List(31))),
      ];
      for (final json in broken) {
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

      // Right lengths, wrong bytes: that is a passphrase failure at unlock.
      final tampered = KeyBundleV1.fromJson(
        withField('masterKeyByKek', wrappedWith()),
      );
      await expectLater(
        setup.unlockWithPassphrase(tampered, 'pw'),
        throwsA(isA<WrongPassphrase>()),
      );

      // Unpadded base64 is still accepted.
      final unpadded = Map<String, dynamic>.of(good)
        ..['kdfSalt'] = (good['kdfSalt'] as String).replaceAll('=', '');
      expect(KeyBundleV1.fromJson(unpadded).kdfSalt, created.bundle.kdfSalt);
    },
  );
}
