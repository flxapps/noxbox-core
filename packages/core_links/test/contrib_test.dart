import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:core_crypto/testing.dart';
import 'package:core_links/core_links.dart';
import 'package:test/test.dart';

/// Written by the libsodium the viewer page carries (`tool/link_viewer/vendor/`),
/// with the calls and layout a page uses to add a photo to a link.
final Map<String, dynamic> _fixture = jsonDecode(
  File('test/fixtures/contrib_v1.json').readAsStringSync(),
) as Map<String, dynamic>;

Uint8List _b64(String key) =>
    base64Decode(base64.normalize(_fixture[key] as String));

Uint8List _b64Url(String key) =>
    base64Url.decode(base64Url.normalize(_fixture[key] as String));

void main() {
  final sodium = loadSodiumForTests();

  test(
    'a contribution sealed in the browser opens with the link key pair',
    () async {
      Future<(ContribMeta, Uint8List)> open(
        Uint8List object,
        Uint8List sk,
      ) async {
        final out = BytesBuilder();
        final meta = await ContribOpener(sodium).open(
          Stream.fromIterable([
            // Pieces that fit no frame, as a network read delivers them.
            for (var at = 0; at < object.length; at += 333)
              object.sublist(at, (at + 333).clamp(0, object.length)),
          ]),
          publicKey: _b64Url('pk'),
          secretKey: sk,
          maxBytes: kLinkAddMaxBytes,
          write: (chunk) async => out.add(chunk),
        );
        return (meta, out.takeBytes());
      }

      final object = _b64('object');
      final (meta, file) = await open(object, _b64Url('sk'));
      expect(file, _b64('file'));
      expect(meta.size, file.length);
      expect(meta.from, 'Anna');
      expect(meta.mime, 'image/png');
      expect(meta.lastModifiedMs, 1730000000000);
      expect(contribSafeName(meta.name), 'hidden.png');
      // Written by a page from before upload ids.
      expect(meta.uploadId, isNull);

      final tampered = Uint8List.fromList(object)..[object.length - 3] ^= 1;
      await expectLater(
        open(tampered, _b64Url('sk')),
        throwsA(
          isA<ContribRefused>().having(
            (e) => e.fault,
            'fault',
            ContribFault.stream,
          ),
        ),
      );
      await expectLater(
        open(object, Uint8List(32)),
        throwsA(
          isA<ContribRefused>().having(
            (e) => e.fault,
            'fault',
            ContribFault.key,
          ),
        ),
      );
      await expectLater(
        // Everything but the final message, whose 87 bytes hold the whole PNG.
        open(
          Uint8List.sublistView(object, 0, object.length - 87),
          _b64Url('sk'),
        ),
        throwsA(
          isA<ContribRefused>().having(
            (e) => e.fault,
            'fault',
            ContribFault.truncated,
          ),
        ),
      );
    },
  );

  test('a header or metadata from a stranger is read with suspicion', () {
    Matcher refused(ContribFault fault) =>
        throwsA(isA<ContribRefused>().having((e) => e.fault, 'fault', fault));
    final header = Uint8List(kContribHeaderBytes)
      ..setAll(0, kContribMagic)
      ..[4] = 1;
    expect(ContribHeader.parse(header).sealedKey, hasLength(80));
    expect(
      () => ContribHeader.parse(header.sublist(0, 60)),
      refused(ContribFault.truncated),
    );
    expect(
      () => ContribHeader.parse(Uint8List.fromList(header)..[0] = 0x50),
      refused(ContribFault.magic),
    );
    expect(
      () => ContribHeader.parse(Uint8List.fromList(header)..[4] = 2),
      refused(ContribFault.version),
    );

    Uint8List padded(Object doc, {int size = kContribMetaBytes}) {
      final json = utf8.encode(jsonEncode(doc));
      return Uint8List(size)
        ..fillRange(0, size, 0x20)
        ..setAll(0, json);
    }

    ContribMeta parse(Object doc) =>
        ContribMeta.parse(padded(doc), maxBytes: 1000);
    final good = {
      'v': 1,
      'name': 'IMG_1.jpg',
      'size': 10,
      'mime': 'image/jpeg',
      'lastModified': 1730000000000,
      'from': ' Anna\n\u202eBen\u0000  ',
    };
    final meta = parse(good);
    expect(meta.from, 'Anna Ben');
    expect(meta.size, 10);
    expect(meta.uploadId, isNull);
    final id = '0123456789abcdef' * 2;
    expect(parse({...good, 'id': id}).uploadId, id);
    // Not an id, and no reason to refuse the photo either.
    for (final bad in <Object>[
      id.toUpperCase(),
      '$id ',
      id.substring(1),
      '../../${id.substring(6)}',
      7,
      {'id': id},
    ]) {
      expect(parse({...good, 'id': bad}).uploadId, isNull, reason: '$bad');
    }

    expect(
      () => ContribMeta.parse(
        padded(good, size: kContribMetaBytes + 1),
        maxBytes: 1000,
      ),
      refused(ContribFault.meta),
    );
    expect(
      () => ContribMeta.parse(Uint8List.fromList([0xff, 0xfe]), maxBytes: 1000),
      refused(ContribFault.meta),
    );
    expect(() => parse(['not', 'an', 'object']), refused(ContribFault.meta));
    expect(() => parse({...good, 'v': 2}), refused(ContribFault.version));
    for (final bad in <Map<String, Object?>>[
      {...good, 'name': null},
      {...good, 'name': 7},
      {...good, 'name': 'x' * 1025},
      {...good, 'size': '10'},
      {...good, 'size': 0},
      {...good, 'size': 1.5},
      {...good, 'from': 3},
    ]) {
      expect(() => parse(bad), refused(ContribFault.field), reason: '$bad');
    }
    expect(
      () => parse({...good, 'size': 1001}),
      refused(ContribFault.tooLarge),
    );
    expect(parse({...good, 'mime': 'text/html; x=<script>'}).mime, isNull);
    expect(parse({...good, 'lastModified': 'today'}).lastModifiedMs, isNull);
    expect(plausibleContribDate(-5, 1730000000000), isNull);
    expect(plausibleContribDate(4102444800000, 1730000000000), isNull);
    expect(
      parse({...good, 'from': 'x' * 500}).from,
      hasLength(kContribMaxFrom),
    );

    expect(contribSafeName(r'..\..\evil:name?.jpg'), 'evil_name_.jpg');
    expect(contribSafeName('\u202egnp.exe', extension: 'png'), 'gnp.exe');
    expect(
      contribSafeName('Screenshot 12.30', extension: 'png'),
      'Screenshot 12.30.png',
    );
    expect(contribSafeName('...', extension: 'jpg'), 'photo.jpg');
    expect(
      utf8.encode(contribSafeName('${'ü' * 300}.heic')).length,
      lessThanOrEqualTo(200),
    );
  });

  test('adding without asking stops at 200 files or 2 GB a day', () {
    const now = 1730000000000;
    const hour = 3600 * 1000;
    final day = kContribAutoWindow.inMilliseconds;
    // 199 in the last day, and 50 from exactly a day ago that no longer count.
    final history = <ContribAutoEntry>[
      (ms: now - day, files: 50, bytes: 10),
      (ms: now - 23 * hour, files: 150, bytes: 10),
      (ms: now - hour, files: 49, bytes: 10),
    ];
    expect(contribAutoRoom(history, [1, 1, 1], now), 1);
    expect(contribAutoRoom(history, [1, 1, 1], now + 23 * hour), 3);
    // Bytes run out before files do, and what came later waits too.
    final full = <ContribAutoEntry>[
      (ms: now - hour, files: 1, bytes: kContribAutoBytes - 100),
    ];
    expect(contribAutoRoom(full, [60, 41, 1], now), 1);
    expect(contribAutoRoom(full, [100], now), 1);
    expect(contribAutoRoom(full, [101], now), 0);
    // A batch from a clock set ahead says nothing about today.
    expect(
      contribAutoRoom([(ms: now + hour, files: 200, bytes: 0)], [1], now),
      1,
    );
    expect(contribAutoRoom(const [], List.filled(250, 1), now), 200);
    expect(contribAutoRecent(history, now), hasLength(2));
  });
}
