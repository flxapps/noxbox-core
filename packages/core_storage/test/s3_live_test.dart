@Timeout(Duration(minutes: 20))
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import 'object_store_contract.dart';

/// The contract against a real S3 bucket used for nothing else. Skipped
/// unless `NOXBOX_LIVE_S3_ENDPOINT`, `_REGION`, `_BUCKET`, `_ACCESS_KEY` and
/// `_SECRET_KEY` are set; `NOXBOX_LIVE_S3_PATH_STYLE=1` asks for path-style
/// addresses.
///
/// The keys of a provider like Hetzner reach every bucket of their project,
/// the library's too, so before anything is written the suite makes sure the
/// bucket is not a library: it refuses one that holds a key bundle or any
/// object outside what the live suites leave behind ([liveTestPrefixes]).
/// Nothing it prints names the bucket or a key.
///
/// After the contract it finds out what the provider does with multipart
/// uploads beyond it, under `live/run-<random>/`: part listing, a conditional
/// completion, a completion sent twice, the ETag of an assembled object, a
/// resume from a second client, and a listing of unfinished uploads by prefix.
void main() {
  final env = Platform.environment;
  String v(String name) => env[name] ?? '';
  final enabled = [
    'NOXBOX_LIVE_S3_ENDPOINT',
    'NOXBOX_LIVE_S3_REGION',
    'NOXBOX_LIVE_S3_BUCKET',
    'NOXBOX_LIVE_S3_ACCESS_KEY',
    'NOXBOX_LIVE_S3_SECRET_KEY',
  ].every((n) => v(n).isNotEmpty);

  S3ObjectStore open({http.Client? client}) => S3ObjectStore(
        client: client,
        S3Config(
          endpoint: Uri.parse(v('NOXBOX_LIVE_S3_ENDPOINT')),
          region: v('NOXBOX_LIVE_S3_REGION'),
          bucket: v('NOXBOX_LIVE_S3_BUCKET'),
          accessKey: v('NOXBOX_LIVE_S3_ACCESS_KEY'),
          secretKey: v('NOXBOX_LIVE_S3_SECRET_KEY'),
          pathStyle: v('NOXBOX_LIVE_S3_PATH_STYLE') == '1' ? true : null,
        ),
      );

  group(
    'S3 live',
    skip: enabled ? false : 'no live S3 bucket configured',
    () {
      late S3ObjectStore store;
      final run =
          'live/run-${Random.secure().nextInt(1 << 32).toRadixString(16)}/';

      setUpAll(() async {
        store = open();
        // A library bucket always holds its key bundle; a test bucket holds
        // at most what an earlier run left under these two prefixes.
        expect(await store.head('keys/bundle.v1'), isNull,
            reason: 'this bucket holds a library; the suite will not touch it');
        var foreign = 0;
        await for (final o in store.listAll(prefix: '')) {
          if (!liveTestPrefixes.any(o.key.startsWith)) foreign++;
          if (foreign > 0) break;
        }
        expect(foreign, 0,
            reason: 'this bucket holds other objects; use an empty one');
        final probe = await store.probe();
        stdout.writeln(
          'live probe: ok ${probe.ok}, list ${probe.canList}, '
          'write ${probe.canWrite}, If-None-Match ${probe.supportsIfNoneMatch}, '
          'If-Match ${probe.supportsIfMatch}',
        );
        expect(probe.ok, isTrue, reason: 'the probe failed');
      });

      tearDownAll(() async {
        // Whatever a failed test left: only the contract's prefix and this
        // run's own.
        final left = <String>[];
        for (final prefix in ['contract/', run]) {
          await for (final o in store.listAll(prefix: prefix)) {
            left.add(o.key);
          }
        }
        if (left.isNotEmpty) await store.deleteMany(left);
        var aborted = 0;
        await for (final u in store.listMultipartUploads(prefix: '')) {
          if (!u.key.startsWith(run)) continue;
          await store.abortMultipartUpload(u.key, u.uploadId);
          aborted++;
        }
        stdout.writeln(
          'left behind and removed: ${left.length}, uploads aborted: $aborted',
        );
        store.close();
      });

      objectStoreContract('live S3', () => store);

      test('listed parts, a conditional completion and the assembled ETag',
          () async {
        final key = '${run}mp-a';
        final part1 = _bytes(5 * 1024 * 1024, 1);
        final part2 = _bytes(100 * 1024, 2);
        final id = await store.createMultipartUpload(key);
        final e1 = await store.uploadPart(key, id, 1, part1);
        final e2 = await store.uploadPart(key, id, 2, part2);

        final listed = await store.listParts(key, id);
        expect([for (final p in listed) p.partNumber], [1, 2]);
        expect([for (final p in listed) p.size], [part1.length, part2.length]);
        expect(etagsEqual(listed[0].etag, e1.etag), isTrue);
        expect(etagsEqual(listed[1].etag, e2.etag), isTrue);
        stdout.writeln('ListParts: 2 parts with sizes and ETags as sent');

        final info = await store.completeMultipartUpload(key, id, [e1, e2]);
        expect(info.size, part1.length + part2.length);
        final assembled = multipartEtagOf([e1, e2]);
        stdout.writeln(
          'assembled ETag is the MD5 of the part MD5s: '
          '${etagsEqual(info.etag, assembled)}',
        );
        expect(etagsEqual(info.etag, assembled), isTrue);
        final back = await store.get(key);
        expect(back.length, info.size);
        expect(back.sublist(0, 32), part1.sublist(0, 32));
        expect(back.sublist(back.length - 32), part2.sublist(part2.length - 32));

        // The same completion again, as a retry after a lost answer sends it.
        String again;
        try {
          await store.completeMultipartUpload(key, id, [e1, e2]);
          again = 'ok';
        } on StoreException catch (e) {
          again = '${e.statusCode} ${e.code}';
        }
        stdout.writeln('a second completion of the same upload: $again');

        // A second upload to the taken key, completed with If-None-Match. The
        // store sends no condition on a completion, so the header goes in
        // below the signature, which S3 allows for a header it does not sign.
        final client = _WithHeader('if-none-match', '*');
        final conditional = open(client: client);
        try {
          final id2 = await conditional.createMultipartUpload(key);
          final other = _bytes(5 * 1024 * 1024, 3);
          final f1 = await conditional.uploadPart(key, id2, 1, other);
          String taken;
          try {
            await conditional.completeMultipartUpload(key, id2, [f1]);
            final now = await store.get(key, start: 0, end: 31);
            taken = _same(now, other.sublist(0, 32))
                ? 'ignored, the object was replaced'
                : 'answered 200, the object stayed';
          } on PreconditionFailed {
            taken = 'refused with 412';
          } on StoreException catch (e) {
            taken = 'refused (${e.statusCode} ${e.code})';
          } finally {
            await conditional.abortMultipartUpload(key, id2);
          }
          stdout.writeln('complete with If-None-Match on a taken key: $taken');
        } finally {
          client.close();
        }
      });

      test('a second client resumes an upload the first one left', () async {
        final key = '${run}mp-resumed';
        final part1 = _bytes(5 * 1024 * 1024, 4);
        final part2 = _bytes(5 * 1024 * 1024, 5);
        final part3 = _bytes(64 * 1024, 6);
        final first = open();
        final id = await first.createMultipartUpload(key);
        final e1 = await first.uploadPart(key, id, 1, part1);
        first.close();

        final second = open();
        try {
          final listed = await second.listParts(key, id);
          expect(listed, hasLength(1));
          expect(listed.single.size, part1.length);
          expect(etagsEqual(listed.single.etag, e1.etag), isTrue);
          final e2 = await second.uploadPart(key, id, 2, part2);
          final e3 = await second.uploadPart(key, id, 3, part3);
          final recorded = PartEtag(1, listed.single.etag);
          final info =
              await second.completeMultipartUpload(key, id, [recorded, e2, e3]);
          final back = await second.get(key);
          expect(back.length, info.size);
          expect(back, [...part1, ...part2, ...part3]);
          stdout.writeln('resumed by a second client: ${back.length} bytes back');
        } finally {
          second.close();
        }
      });

      test('unfinished uploads are listed by prefix and go when aborted',
          () async {
        final key = '${run}mp-left';
        final id = await store.createMultipartUpload(key);
        await store.uploadPart(key, id, 1, _bytes(1024, 7));
        final byPrefix = await store
            .listMultipartUploads(prefix: run)
            .where((u) => u.uploadId == id)
            .toList();
        final byAll = await store
            .listMultipartUploads(prefix: '')
            .where((u) => u.uploadId == id)
            .toList();
        stdout.writeln(
          'unfinished upload listed under its run prefix: ${byPrefix.length}, '
          'without a prefix: ${byAll.length}, '
          'with a start time: ${byAll.isNotEmpty && byAll.single.initiated != null}',
        );
        expect(byAll, hasLength(1));
        await store.abortMultipartUpload(key, id);
        await expectLater(
          store.listParts(key, id),
          throwsA(isA<StoreException>()
              .having((e) => e.code, 'code', 'NoSuchUpload')),
        );
        final after = await store
            .listMultipartUploads(prefix: '')
            .where((u) => u.uploadId == id)
            .toList();
        expect(after, isEmpty);
      });
    },
  );
}

/// Prefixes the live suites write under. A bucket holding anything else is
/// not a test bucket.
const liveTestPrefixes = ['contract/', 'probe/', 'live/', 'links/'];

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Adds one header to every completion of a multipart upload.
class _WithHeader extends http.BaseClient {
  _WithHeader(this.name, this.value);

  final String name;
  final String value;
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final completes = request.method == 'POST' &&
        request.url.queryParameters.containsKey('uploadId');
    if (completes) request.headers[name] = value;
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

Uint8List _bytes(int length, int seed) {
  final rnd = Random(seed);
  return Uint8List.fromList(List.generate(length, (_) => rnd.nextInt(256)));
}
