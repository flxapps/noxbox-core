import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

/// Registers the behavioural contract every [ObjectStore] has to meet.
///
/// [open] is called once per group; every test works under its own random
/// prefix so a shared real bucket stays clean. [minPartBytes] is the smallest
/// non-final multipart part the backend accepts (5 MiB on S3 and MinIO); a
/// store whose [StoreCapabilities.partSize] fixes it gets parts of that size.
/// What [capabilitiesOf] says a store cannot do is skipped.
void objectStoreContract(
  String name,
  FutureOr<ObjectStore> Function() open, {
  FutureOr<void> Function(ObjectStore store)? close,
  int minPartBytes = 5 * 1024 * 1024,
}) {
  final defaultPartBytes = minPartBytes;
  group('$name ObjectStore contract', () {
    late ObjectStore store;
    late String p;
    final rnd = Random();

    setUpAll(() async {
      store = await open();
    });

    tearDownAll(() async {
      if (close != null) await close(store);
    });

    setUp(() {
      p = 'contract/${rnd.nextInt(1 << 30).toRadixString(16)}/';
    });

    tearDown(() async {
      final keys = await store.listAll(prefix: p).map((o) => o.key).toList();
      if (keys.isNotEmpty) await store.deleteMany(keys);
    });

    test('put, head, get, delete round trip', () async {
      final bytes = _bytes(1234, seed: 1);
      final info = await store.put('${p}a', bytes);
      expect(info.key, '${p}a');
      expect(info.size, 1234);

      final h = await store.head('${p}a');
      expect(h, isNotNull);
      expect(h!.size, 1234);
      expect(h.etag, isNotNull);

      expect(await store.get('${p}a'), bytes);
      expect(await store.head('${p}missing'), isNull);
      expect(() => store.get('${p}missing'), throwsA(isA<ObjectNotFound>()));

      await store.delete('${p}a');
      expect(await store.head('${p}a'), isNull);
      // Deleting an absent key is not an error.
      await store.delete('${p}a');
    });

    test('keys needing URL encoding survive put, head, get, list', () async {
      final keys = [
        '${p}sp ace.bin',
        '${p}plu+s.bin',
        '${p}uni✓code/ü.bin',
        '${p}per%cent.bin',
        '${p}til~de(1)[2]\$,;=.bin',
        '${p}ques?tion&amp.bin',
        "${p}st*ar!ex'cl(am).bin",
      ];
      for (final k in keys) {
        await store.put(k, utf8.encode(k));
      }
      for (final k in keys) {
        expect((await store.head(k))?.size, utf8.encode(k).length, reason: k);
        expect(utf8.decode(await store.get(k)), k);
      }
      final listed = await store.listAll(prefix: p).map((o) => o.key).toList();
      expect(listed, containsAll(keys));
      await store.deleteMany(keys);
      for (final k in keys) {
        expect(await store.head(k), isNull, reason: k);
      }
    });

    test('keys with dot segments are rejected before any request', () async {
      for (final k in ['${p}a/./b', '${p}a/../b', '$p.', '']) {
        await expectLater(
          store.put(k, Uint8List.fromList([1])),
          throwsA(isA<StoreException>().having((e) => e.code, 'code', 'InvalidKey')),
          reason: k,
        );
      }
      // Names that merely contain dots are ordinary keys.
      await store.put('$p.hidden/..twice/x...', Uint8List.fromList([1]));
      expect(await store.get('$p.hidden/..twice/x...'), [1]);
    });

    test('listing orders keys by code point, not by UTF-16 unit', () async {
      // U+FF01 is one UTF-16 unit above the surrogates that encode U+1F600,
      // but its UTF-8 bytes (EF BC 81) sort before them (F0 9F 98 80).
      final keys = ['${p}o/\u{1F600}', '${p}o/\uFF01', '${p}o/z', '${p}o/\u00FC'];
      for (final k in keys) {
        await store.put(k, Uint8List.fromList([1]));
      }
      final listed = await store.list(prefix: '${p}o/');
      expect(listed.objects.map((o) => o.key).toList(),
          ['${p}o/z', '${p}o/\u00FC', '${p}o/\uFF01', '${p}o/\u{1F600}']);
      final after = await store.list(prefix: '${p}o/', startAfter: '${p}o/\uFF01');
      expect(after.objects.map((o) => o.key).toList(), ['${p}o/\u{1F600}']);
    });

    test('range get is inclusive and partial ranges work', () async {
      final bytes = _bytes(100, seed: 2);
      await store.put('${p}r', bytes);
      expect(await store.get('${p}r', start: 0, end: 9), bytes.sublist(0, 10));
      expect(await store.get('${p}r', start: 90), bytes.sublist(90));
      expect(await store.get('${p}r', start: 95, end: 1000), bytes.sublist(95));
      final streamed = await store.getStream('${p}r', start: 10, end: 19);
      final collected = BytesBuilder();
      await for (final chunk in streamed) {
        collected.add(chunk);
      }
      expect(collected.takeBytes(), bytes.sublist(10, 20));
    });

    test('getStream delivers the whole object and fails early when missing',
        () async {
      final bytes = _bytes(200 * 1024, seed: 3);
      await store.put('${p}s', bytes);
      final s = await store.getStream('${p}s');
      final collected = BytesBuilder();
      await for (final chunk in s) {
        collected.add(chunk);
      }
      expect(collected.takeBytes(), bytes);
      expect(() => store.getStream('${p}nope'), throwsA(isA<ObjectNotFound>()));
    });

    test('list is lexicographic with startAfter, truncation and delimiter',
        () async {
      final names = ['b/1', 'a/2', 'a/1', 'c', 'a/x/3', 'd/1', 'd/2'];
      for (final n in names) {
        await store.put('$p$n', Uint8List.fromList([1]));
      }
      final all = await store.list(prefix: p);
      expect(all.objects.map((o) => o.key).toList(),
          ['a/1', 'a/2', 'a/x/3', 'b/1', 'c', 'd/1', 'd/2'].map((n) => '$p$n'));
      expect(all.isTruncated, isFalse);
      expect(all.nextStartAfter, isNull);

      final after = await store.list(prefix: p, startAfter: '${p}a/2');
      expect(after.objects.first.key, '${p}a/x/3');

      final page1 = await store.list(prefix: p, maxKeys: 3);
      expect(page1.objects.length, 3);
      expect(page1.isTruncated, isTrue);
      expect(page1.nextStartAfter, '${p}a/x/3');
      final page2 = await store.list(prefix: p, maxKeys: 3, startAfter: page1.nextStartAfter);
      expect(page2.objects.map((o) => o.key), ['${p}b/1', '${p}c', '${p}d/1']);
      final page3 = await store.list(prefix: p, maxKeys: 3, startAfter: page2.nextStartAfter);
      expect(page3.objects.map((o) => o.key), ['${p}d/2']);
      expect(page3.isTruncated, isFalse);

      final grouped = await store.list(prefix: p, delimiter: '/');
      expect(grouped.commonPrefixes, ['${p}a/', '${p}b/', '${p}d/']);
      expect(grouped.objects.map((o) => o.key), ['${p}c']);
      final sub = await store.list(prefix: '${p}a/', delimiter: '/');
      expect(sub.commonPrefixes, ['${p}a/x/']);
      expect(sub.objects.map((o) => o.key), ['${p}a/1', '${p}a/2']);

      // Paging with a delimiter never repeats a prefix.
      final seen = <String>[];
      String? cursor;
      while (true) {
        final page = await store.list(prefix: p, delimiter: '/', maxKeys: 2, startAfter: cursor);
        seen.addAll(page.commonPrefixes);
        seen.addAll(page.objects.map((o) => o.key));
        if (!page.isTruncated) break;
        cursor = page.nextStartAfter;
        expect(cursor, isNotNull);
      }
      expect(seen.length, 4);
      expect(seen.toSet(), {'${p}a/', '${p}b/', '${p}c', '${p}d/'});
      expect(await store.listPrefixes(p), ['${p}a/', '${p}b/', '${p}d/']);
    });

    test(
        'If-Match writes over the matching ETag and refuses a stale one, '
        'or reports no support', () async {
      final first = await store.put('${p}im', Uint8List.fromList([1]));
      final fetched = await store.getWithInfo('${p}im');
      expect(fetched.bytes, [1]);
      expect(fetched.etag, isNotNull);
      expect(etagsEqual(fetched.etag, first.etag), isTrue);
      expect(etagsEqual(fetched.etag, (await store.head('${p}im'))?.etag), isTrue);

      Object? error;
      ObjectInfo? second;
      try {
        second = await store.put('${p}im', Uint8List.fromList([2]),
            ifMatch: fetched.etag);
      } on StoreException catch (e) {
        error = e;
      }
      if (error is UnsupportedCondition) {
        // Nothing may have been written.
        expect(await store.get('${p}im'), [1]);
        return;
      }
      expect(error, isNull);
      expect(await store.get('${p}im'), [2]);
      expect(etagsEqual(second!.etag, fetched.etag), isFalse);

      // The ETag read before the second write is stale now.
      Object? staleError;
      try {
        await store.put('${p}im', Uint8List.fromList([3]), ifMatch: fetched.etag);
      } on StoreException catch (e) {
        staleError = e;
      }
      if (staleError == null) {
        // The provider took the header and wrote anyway. The store has to
        // know, or callers would rely on a check that never happens.
        await _expectNoIfMatchSupport(store);
        return;
      }
      expect(staleError, isA<PreconditionFailed>());
      expect(await store.get('${p}im'), [2]);
      // An If-Match on an absent key fails the same way (MinIO answers 404,
      // which the S3 client maps).
      await expectLater(
        store.put('${p}im-missing', Uint8List.fromList([3]), ifMatch: fetched.etag),
        throwsA(isA<PreconditionFailed>()),
      );
    });

    test('If-None-Match refuses a second write or reports no support',
        () async {
      await store.put('${p}once', Uint8List.fromList([1]), ifNoneMatch: true);
      Object? error;
      try {
        await store.put('${p}once', Uint8List.fromList([2]), ifNoneMatch: true);
      } on StoreException catch (e) {
        error = e;
      }
      expect(
        error,
        anyOf(isA<PreconditionFailed>(), isA<UnsupportedCondition>()),
        reason: 'the second conditional write went through',
      );
      expect(await store.get('${p}once'), [1]);
    });

    test('multipart upload assembles parts and rejects a wrong etag', () async {
      final caps = capabilitiesOf(store);
      if (!caps.multipartUpload) {
        await expectLater(
          store.createMultipartUpload('${p}multi'),
          throwsA(isA<StoreException>()
              .having((e) => e.code, 'code', 'NotImplemented')),
        );
        markTestSkipped('no multipart upload on this store');
        return;
      }
      final minPartBytes = caps.partSize ?? defaultPartBytes;
      final part1 = _bytes(minPartBytes, seed: 4);
      final part2 = _bytes(minPartBytes, seed: 5);
      final part3 = _bytes(4096, seed: 6);
      final key = '${p}multi part+✓';
      final id = await store.createMultipartUpload(key);
      final e1 = await store.uploadPart(key, id, 1, part1);
      final e2 = await store.uploadPart(key, id, 2, part2);
      final e3 = await store.uploadPart(key, id, 3, part3);
      expect(e1.partNumber, 1);
      expect(e1.etag, isNotEmpty);

      expect(
        () => store.completeMultipartUpload(
            key, id, [e1, PartEtag(2, '"00000000000000000000000000000000"'), e3]),
        throwsA(isA<StoreException>()),
      );

      final info = await store.completeMultipartUpload(key, id, [e1, e2, e3]);
      expect(info.size, part1.length + part2.length + part3.length);
      final back = await store.get(key);
      expect(back.length, info.size);
      expect(back.sublist(0, 16), part1.sublist(0, 16));
      expect(back.sublist(minPartBytes, minPartBytes + 16), part2.sublist(0, 16));
      expect(back.sublist(back.length - 16), part3.sublist(part3.length - 16));

      final id2 = await store.createMultipartUpload('${p}aborted');
      await store.uploadPart('${p}aborted', id2, 1, part3);
      await store.abortMultipartUpload('${p}aborted', id2);
      expect(await store.head('${p}aborted'), isNull);
    });

    test('copy makes a second object and replaces an existing one', () async {
      final bytes = _bytes(3000, seed: 7);
      await store.put('${p}src', bytes);
      await store.put('${p}dst/x', Uint8List.fromList([9]));
      final info = await store.copy('${p}src', '${p}dst/x', size: bytes.length);
      expect(info.size, bytes.length);
      expect(await store.get('${p}dst/x'), bytes);
      await store.copy('${p}src', '${p}new/deeper/y', size: bytes.length);
      expect(await store.get('${p}new/deeper/y'), bytes);
      expect(await store.get('${p}src'), bytes);
      await expectLater(
        store.copy('${p}missing', '${p}z'),
        throwsA(isA<ObjectNotFound>()),
      );
    });

    test('putStream takes an object from a stream, or is not offered', () async {
      if (!capabilitiesOf(store).streamingUpload) {
        expect(store, isNot(isA<StreamingWrites>()));
        return;
      }
      final writes = store as StreamingWrites;
      final bytes = _bytes(3 * 1024 * 1024 + 17, seed: 8);
      Stream<List<int>> from(int start) async* {
        for (var at = start; at < bytes.length; at += 100000) {
          yield bytes.sublist(at, min(at + 100000, bytes.length));
        }
      }

      var sent = 0;
      final info = await writes.putStream('${p}streamed', bytes.length, from,
          onSent: (n) => sent += n);
      expect(info.size, bytes.length);
      expect(sent, greaterThanOrEqualTo(bytes.length));
      expect(await store.get('${p}streamed'), bytes);
      if (capabilitiesOf(store).conditionalCreate) {
        await expectLater(
          writes.putStream('${p}streamed', bytes.length, from,
              ifNoneMatch: true),
          throwsA(isA<PreconditionFailed>()),
        );
      }
      await expectLater(
        writes.putStream('${p}short', bytes.length + 1, from),
        throwsA(isA<Object>()),
      );
      expect(await store.head('${p}short'), isNull);
    });

    test('space answers used and free bytes or null', () async {
      final room = await spaceOf(store);
      if (room == null) return;
      if (room.usedBytes != null) expect(room.usedBytes, greaterThanOrEqualTo(0));
      if (room.freeBytes != null) expect(room.freeBytes, greaterThanOrEqualTo(0));
    });
  });
}

/// A stale `If-Match` write went through, which is acceptable only when the
/// store itself reports that the provider does not evaluate the header.
Future<void> _expectNoIfMatchSupport(ObjectStore store) async {
  if (store is WebDavObjectStore) {
    expect(store.capabilities.conditionalReplace, isFalse,
        reason: 'the stale If-Match write went through on a server the '
            'probe found to evaluate If-Match');
  } else if (store is S3ObjectStore) {
    final probe = await store.probe();
    expect(probe.supportsIfMatch, isFalse,
        reason: 'the stale If-Match write went through, yet the probe '
            'reports support: $probe');
  } else if (store is MemoryObjectStore) {
    expect(store.supportsIfMatch, isFalse,
        reason: 'the stale If-Match write went through on a store built '
            'with If-Match support');
  } else {
    fail('the stale If-Match write went through');
  }
}

Uint8List _bytes(int n, {required int seed}) {
  final out = Uint8List(n);
  var x = seed * 2654435761 & 0xFFFFFFFF;
  for (var i = 0; i < n; i++) {
    x = (x * 1103515245 + 12345) & 0xFFFFFFFF;
    out[i] = (x >> 16) & 0xFF;
  }
  return out;
}
