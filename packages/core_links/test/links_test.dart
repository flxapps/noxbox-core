import 'dart:convert';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:core_crypto/testing.dart';
import 'package:core_links/core_links.dart';
import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

/// Written once by the libsodium the viewer page carries
/// (`tool/link_viewer/vendor/`), the same calls the page makes. A format drift on
/// either side fails here and not in a recipient's browser.
final Map<String, dynamic> _vector = jsonDecode(
  r'''{"linkKey": "AQIDBAUGBwgJCgsMDQ4PEBESExQVFhcYGRobHB0eHyA=", "fileKey": "yMfGxcTDwsHAv769vLu6ubi3trW0s7KxsK+urayrqqk=", "linkId": "00112233445566778899aabbccddeeff", "manifest": "AQADBgkMDxIVGBseISQnKi0wMzY5PD9CRTtY0B+EII37V6ntQ/TU2+xkcuYWa0xggiJ74GtNVbpx5hRFhZfcQKU5D9BTVGApajjAQ7bILfOO+wUUWTUCCA8/i7paDiACl1cj4Vzy9qbHbPn6Jx18kC5vKp+yhie3U9dg9J6+NqWgqkTuEl9mVuioOmBBf+G1Y10oEg==", "manifestJson": "{\"v\":1,\"title\":\"Für Oma\",\"createdMs\":1700000000000,\"originals\":true,\"sections\":[{\"items\":[0]}],\"items\":[]}", "wrap": {"n": "//79/Pv6+fj39vX08/Lx8O/u7ezr6uno", "c": "1BvoqV2JqF7LM3PMiNyhMHam9ixj+WRJXEnAWqWbwaXCX+gM1QAFN9ajy4gqgxiX"}, "thumb": "AQAHDhUcIyoxOD9GTVRbYmlwd36FjJOaoZkkwJPjXbrYYISuO2+hI3o/+MQTr/886ptB", "salt": "ZGVmZ2hpamtsbW5vcHFycw==", "lock": {"v": 1, "alg": "argon2id13", "ops": 1, "mem": 8388608, "n": "KCkqKywtLi8wMTIzNDU2Nzg5Ojs8PT4/", "c": "NlOP0ZyWttSK83wc8R+1liS0cL5xZzGPo0dNrTPnTJX7b0PEwqFzA1bexw83PQxM"}}''',
) as Map<String, dynamic>;

class _Library implements LinkLibrary {
  _Library(this.sodium, this.keys);

  final SodiumSumo sodium;
  final Map<String, SecureKey> keys;

  @override
  Future<LinkContent> contentOf(LinkConfig config) async => LinkContent(
    [
      LinkSection(null, ['shared']),
    ],
    {
      'shared': const LinkFile(
        id: 'shared',
        kind: 'image',
        fileName: 'IMG_1.jpg',
        captureMs: 1700000000000,
        caption: 'Am See',
        width: 4000,
        height: 3000,
        thumbSBytes: 100,
        thumbLBytes: 100,
        originalBytes: 100,
      ),
    },
  );

  @override
  Future<Wrapped?> wrapFileKey(String fileId, Uint8List linkKey) async =>
      LinkCrypto(sodium).wrapFileKey(keys[fileId]!, linkKey);
}

class _Records implements LinkRecords {
  LinkConfig? config;
  LinkState state = LinkState.live;

  @override
  Future<List<LinkRecord>> all() async => [LinkRecord(config!, state)];
  @override
  Future<LinkRecord?> byId(String id) async => LinkRecord(config!, state);
  @override
  Future<void> saveConfig(LinkConfig c) async => config = c;
  @override
  Future<void> markWithdrawn(String id) async => state = LinkState.withdrawn;
  @override
  Future<void> markGone(String id) async => state = LinkState.gone;
  @override
  Future<void> saveSize(String id, int count, int bytes) async {}
  @override
  Future<void> saveReport(String id, LinkReport report) async {}
  @override
  Future<List<String>> goneNotSwept() async => const [];
  @override
  Future<void> markSwept(String id) async {}
  @override
  Future<String?> digestOf(String id) async => null;
  @override
  Future<void> saveDigest(String id, String digest) async {}
  @override
  Future<int?> addUntilOf(String id) async => null;
  @override
  Future<void> saveAddUntil(String id, int? untilMs) async {}
  @override
  Future<int> addWaitingOf(String id) async => 0;
}

void main() {
  final sodium = loadSodiumForTests();
  final crypto = LinkCrypto(sodium);
  Uint8List b64(String key) => base64Decode(_vector[key] as String);

  group('what the viewer library wrote opens here', () {
    test('manifest under the link key, bound to its object', () {
      final json = crypto.openManifest(
        b64('manifest'),
        b64('linkKey'),
        _vector['linkId'] as String,
      );
      expect(json, _vector['manifestJson']);
      expect(
        () => crypto.openManifest(
          b64('manifest'),
          b64('linkKey'),
          'ffffffffffffffffffffffffffffffff',
        ),
        throwsA(isA<CryptoFailure>()),
      );
    });

    test('wrapped file key, and a thumb sealed under it', () {
      final wrapped = Wrapped.fromJson(
        Map<String, dynamic>.from(_vector['wrap'] as Map),
      );
      final linkKey = Keys.fromBytes(sodium, b64('linkKey'));
      final fileKey = KeyWrap.unwrap(sodium, wrapped, linkKey);
      expect(Keys.export(fileKey), b64('fileKey'));
      expect(
        utf8.decode(
          BlobCrypto.open(
            sodium,
            b64('thumb'),
            fileKey,
            ad: 'files/abc/thumb_s',
          ),
        ),
        'jpeg bytes',
      );
    });

    test('lock with a non-ASCII password', () {
      final lock = Uint8List.fromList(utf8.encode(jsonEncode(_vector['lock'])));
      expect(crypto.openLock(lock, 'Sömmer 2026', b64('salt')), b64('linkKey'));
      expect(
        () => crypto.openLock(lock, 'Sommer 2026', b64('salt')),
        throwsA(isA<CryptoFailure>()),
      );
    });
  });

  group('manifest parsing', () {
    Map<String, dynamic> wrap() => {'n': 'AAAA', 'c': 'AAAA'};

    test('takes what it knows and drops names that are not names', () {
      final name = 'a' * 32;
      final m = LinkManifest.fromJson({
        'v': 1,
        'title': 'Sommer',
        'createdMs': 5,
        'originals': true,
        'future': {'x': 1},
        'sections': [
          {
            'title': 'Eins',
            'items': [0, 1, 99, -1, 'x'],
          },
          'junk',
        ],
        'items': [
          {
            'id': 'f1',
            'k': wrap(),
            's': name,
            'l': '../../keys/bundle.v1',
            'r': 7,
          },
          {
            'id': 'f2',
            'k': wrap(),
            'o': 'manifest',
            'kind': 'video',
            'dur': 900,
          },
        ],
      });
      expect(m.title, 'Sommer');
      expect(m.sections.single.items, [0, 1]);
      expect(m.items[0].thumbS, name);
      expect(m.items[0].thumbL, isNull);
      expect(m.items[0].quarterTurns, 3);
      expect(m.items[1].original, isNull);
      expect(m.objectNames, {name});
    });

    test('what a visitor\'s page reads about its uploads holds its shape', () {
      final id = 'c' * 32;
      Map<String, dynamic> item(Object? up) => {
        'id': 'f',
        'k': wrap(),
        's': 'a' * 32,
        'up': up,
      };
      final m = LinkManifest.fromJson({
        'v': 1,
        'sections': [
          {
            'items': [0, 1, 2, 3, 4],
          },
        ],
        'items': [
          item(id),
          item('C' * 32),
          item('${'c' * 31}/'),
          item(7),
          {'id': 'old', 'k': wrap()},
        ],
        'add': {
          'pk': 'x',
          'prefix': 'inbox/x/',
          'fields': {'policy': 'p'},
          'maxBytes': 10,
          'untilMs': 5,
          'waiting': 3,
          'auto': true,
        },
      });
      expect(
        [for (final i in m.items) i.uploadIds],
        [
          [id],
          [],
          [],
          [],
          [],
        ],
      );
      expect(m.items.first.toJson()['up'], [id]);
      expect(
        LinkItem.fromJson(item([id, 'd' * 32, id, 'e', 3, 'f' * 32])).uploadIds,
        [id, 'd' * 32, 'f' * 32],
      );
      expect(
        linkUploadIds([
          for (var n = 0; n < 30; n++) n.toRadixString(16).padLeft(32, '0'),
        ]),
        hasLength(kLinkUploadIdsKept),
      );
      expect(m.items.last.toJson().containsKey('up'), isFalse);
      expect(m.add!.waiting, 3);
      expect(m.add!.auto, isTrue);
      for (final (waiting, auto) in <(Object?, Object?)>[
        (-2, 'yes'),
        ('3', 1),
        (2.5, null),
        (null, false),
      ]) {
        final add = ManifestAdd.fromJson({
          'pk': 'x',
          'prefix': 'inbox/x/',
          'fields': {'policy': 'p'},
          'maxBytes': 10,
          'untilMs': 5,
          'waiting': waiting,
          'auto': auto,
        })!;
        expect((add.waiting, add.auto), (0, false), reason: '$waiting $auto');
        expect(add.toJson().keys, isNot(contains('waiting')));
      }
    });

    test('an edit\'s tone is held to its range and is an edit on its own', () {
      final edit = LinkEdit.fromJson({
        't': {
          'sh': 0.6,
          'hi': -3,
          'ct': '0.5',
          'vb': 1e300,
          'cl': null,
          'dn': -0.4,
          'sp': 2,
          'xx': 1,
        },
      })!;
      expect(
        edit.tone,
        const LinkTone(shadows: 0.6, highlights: -1, vibrance: 1, sharpen: 1),
      );
      expect(edit.isCropped, isFalse);
      expect(edit.toJson(), {
        't': {'hi': -1.0, 'sh': 0.6, 'vb': 1.0, 'sp': 1.0},
      });
      expect(
        LinkEdit.fromJson({
          't': {'dn': 0.3},
        })?.tone,
        const LinkTone(denoise: 0.3),
      );
      expect(
        LinkEdit.fromJson({
          't': {'sh': 0, 'ct': 'x'},
        }),
        isNull,
      );
      expect(
        LinkEdit.fromJson({
          't': [0.5],
        }),
        isNull,
      );
    });

    test('a newer version is left alone, a broken one is refused', () {
      expect(
        () => LinkManifest.fromJson({'v': 2, 'items': [], 'sections': []}),
        throwsA(isA<UnsupportedManifest>()),
      );
      expect(
        () => LinkManifest.fromJson({'v': 1, 'items': 'x', 'sections': []}),
        throwsFormatException,
      );
      for (final broken in <Map<String, dynamic>>[
        {
          'v': 1,
          'items': ['junk'],
          'sections': [],
        },
        {
          'v': 1,
          'items': [
            {
              'id': 'f',
              'k': {'n': 'AAAA'},
            },
          ],
          'sections': [],
        },
        {'v': 1, 'items': [], 'sections': [], 'createdMs': 'yesterday'},
        {
          'v': 1,
          'items': [],
          'sections': [
            {'items': 'x'},
          ],
        },
      ]) {
        expect(
          () => LinkManifest.fromJson(broken),
          throwsFormatException,
          reason: '$broken',
        );
      }
    });

    test('a fragment holds a key or a salt, never both', () {
      final id = '0' * 32;
      final key = Uint8List(32);
      final open = LinkFragment.parse(LinkFragment.open(id, key).encode());
      expect(open.linkKey, key);
      final locked = LinkFragment.parse(
        LinkFragment.locked(id, Uint8List(16)).encode(),
      );
      expect(locked.linkKey, isNull);
      expect(locked.salt, Uint8List(16));
      expect(() => LinkFragment.parse('nope'), throwsFormatException);
    });
  });

  test(
    'uploads from a page count only where the form is held to its prefix',
    () async {
      Future<bool?> probe(MemoryObjectStore store) async {
        final result = await LinkAccessProber(store, store).probe();
        expect(result, isA<LinkProbeReady>());
        expect(
          store.objects.keys.where(
            (k) => k.startsWith('probe/') || k.startsWith('inbox/'),
          ),
          isEmpty,
        );
        return (result as LinkProbeReady).access.postUpload;
      }

      expect(await probe(MemoryObjectStore()), isTrue);
      // The signature checked and the conditions not: any visitor's form would
      // write anywhere, links/ included.
      expect(
        await probe(MemoryObjectStore()..ignoresPostConditions = true),
        isFalse,
      );
    },
  );

  test(
    'a recipient holds nothing that opens the rest of the library',
    () async {
      final store = MemoryObjectStore();
      final master = Keys.random(sodium);
      final opLog = Keys.random(sodium);
      final collection = Keys.random(sodium);
      final shared = Keys.random(sodium);
      final other = Keys.random(sodium);
      Uint8List seal(SecureKey key, String ad) => BlobCrypto.seal(
        sodium,
        Uint8List.fromList(utf8.encode('secret')),
        key,
        ad: ad,
      );
      for (final slot in ['thumb_s', 'thumb_l', 'original']) {
        await store.put(
          'files/shared/$slot',
          seal(shared, 'files/shared/$slot'),
        );
      }
      final locked = {
        'files/other/thumb_s': seal(other, 'files/other/thumb_s'),
        'ops/d/1': seal(opLog, 'ops/d/1'),
        'collections/c/name': seal(collection, 'collections/c/name'),
        'master': seal(master, 'master'),
      };

      final records = _Records();
      final engine = LinkEngine(
        store: store,
        crypto: crypto,
        library: _Library(sodium, {'shared': shared}),
        records: records,
      );
      final config = LinkConfig(
        id: crypto.newLinkId(),
        linkKey: crypto.randomKey(),
        nameKey: crypto.randomKey(),
        title: 'Sommer',
        kind: LinkKind.album,
        createdMs: 1,
        originals: true,
        viewer: kLinkViewerVersion,
      );
      records.config = config;
      const access = LinkAccess(
        mode: LinkAccessMode.acl,
        base: 'https://x',
        probedMs: 0,
      );
      await engine.reconcile(config, access, force: true);

      // All a recipient has: the fragment and what that opens.
      final fragment = LinkFragment.parse(config.fragment.encode());
      final json = crypto.openManifest(
        store.objects[linkManifestKey(fragment.linkId)]!,
        fragment.linkKey!,
        fragment.linkId,
      );
      final manifest = LinkManifest.fromJson(
        jsonDecode(json) as Map<String, dynamic>,
      );
      final linkKey = Keys.fromBytes(sodium, fragment.linkKey!);
      final held = [
        linkKey,
        for (final item in manifest.items)
          KeyWrap.unwrap(sodium, item.wrappedKey, linkKey),
      ];
      expect(held, hasLength(2));

      final copy = manifest.items.single.thumbS!;
      expect(
        utf8.decode(
          BlobCrypto.open(
            sodium,
            store.objects['${linkPrefixOf(fragment.linkId)}$copy']!,
            held[1],
            ad: 'files/shared/thumb_s',
          ),
        ),
        'secret',
      );
      for (final entry in locked.entries) {
        for (final key in held) {
          expect(
            () => BlobCrypto.open(sodium, entry.value, key, ad: entry.key),
            throwsA(isA<CryptoFailure>()),
            reason: entry.key,
          );
        }
      }
      // Only what is under links/ is public, and every object there is.
      for (final key in store.objects.keys) {
        expect(
          store.isPublicObject(key),
          key.startsWith('links/'),
          reason: key,
        );
      }
      expect(
        () => store.put('files/x', Uint8List(1), publicRead: true),
        throwsA(isA<StoreException>()),
      );
      for (final word in [
        'lat',
        'lon',
        'sourcePath',
        'device',
        'tags',
        'people',
      ]) {
        expect(json.contains('"$word"'), isFalse, reason: word);
      }
    },
  );

  test(
    'an ended link that takes photos keeps its inbox until it was collected',
    () async {
      final store = MemoryObjectStore();
      final records = _Records();
      final engine = LinkEngine(
        store: store,
        crypto: crypto,
        library: _Library(sodium, const {}),
        records: records,
      );
      final id = crypto.newLinkId();
      records.config = LinkConfig(
        id: id,
        linkKey: crypto.randomKey(),
        nameKey: crypto.randomKey(),
        title: 'Sommer',
        kind: LinkKind.album,
        createdMs: 1,
        originals: false,
        viewer: kLinkViewerVersion,
        expiresMs: 2,
        add: LinkAdd(
          on: true,
          publicKey: Uint8List(32),
          secretKey: Uint8List(32),
        ),
      );
      final upload = '${linkInboxPrefix(id)}${crypto.newLinkId()}';
      await store.put(linkManifestKey(id), Uint8List(1));
      await store.put(upload, Uint8List(1));

      // Expired before this device opened the upload: the link ends, the
      // upload and the record with its keys stay.
      await engine.pass(null, collected: const {});
      expect(records.state, LinkState.withdrawn);
      expect(store.objects.keys, [upload]);

      await engine.pass(null, collected: {id});
      expect(records.state, LinkState.gone);
      expect(store.objects, isEmpty);
    },
  );
}
