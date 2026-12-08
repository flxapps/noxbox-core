import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

import 'object_store_contract.dart';

void main() {
  objectStoreContract('MemoryObjectStore', MemoryObjectStore.new, minPartBytes: 1024);

  group('MemoryObjectStore specifics', () {
    late MemoryObjectStore store;

    setUp(() => store = MemoryObjectStore());

    Future<void> seed(List<String> keys) async {
      for (final k in keys) {
        await store.put(k, Uint8List.fromList([k.length]));
      }
    }

    test('listing is lexicographic across prefixes', () async {
      await seed(['ops/b/000000000002', 'ops/a/000000000001', 'ops/b/000000000001', 'other']);
      final page = await store.list(prefix: 'ops/');
      expect(page.objects.map((o) => o.key),
          ['ops/a/000000000001', 'ops/b/000000000001', 'ops/b/000000000002']);
    });

    test('startAfter is strict and may name a missing key', () async {
      await seed(['k/1', 'k/3', 'k/5']);
      expect((await store.list(prefix: 'k/', startAfter: 'k/3')).objects.map((o) => o.key), ['k/5']);
      expect((await store.list(prefix: 'k/', startAfter: 'k/2')).objects.map((o) => o.key), ['k/3', 'k/5']);
    });

    test('prefix groups count once against maxKeys and the cursor skips them', () async {
      await seed(['d/a/1', 'd/a/2', 'd/a/3', 'd/b/1', 'd/c']);
      final page = await store.list(prefix: 'd/', delimiter: '/', maxKeys: 2);
      expect(page.commonPrefixes, ['d/a/', 'd/b/']);
      expect(page.objects, isEmpty);
      expect(page.isTruncated, isTrue);
      expect(page.nextStartAfter, 'd/b/1');
      final next = await store.list(prefix: 'd/', delimiter: '/', maxKeys: 2, startAfter: page.nextStartAfter);
      expect(next.commonPrefixes, isEmpty);
      expect(next.objects.map((o) => o.key), ['d/c']);
      expect(next.isTruncated, isFalse);
    });

    test('truncation exposes the last returned key', () async {
      await seed(['t/1', 't/2', 't/3']);
      final page = await store.list(prefix: 't/', maxKeys: 2);
      expect(page.isTruncated, isTrue);
      expect(page.nextStartAfter, 't/2');
      expect(await store.listAll(prefix: 't/').length, 3);
    });

    test('conditional writes can be switched off', () async {
      final plain = MemoryObjectStore(supportsConditionalWrites: false);
      expect(() => plain.put('x', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<UnsupportedCondition>()));
      await store.put('x', Uint8List(1), ifNoneMatch: true);
      expect(() => store.put('x', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<PreconditionFailed>()));
    });

    test('If-Match is refused without conditional writes and writes nothing',
        () async {
      final plain = MemoryObjectStore(supportsConditionalWrites: false);
      final info = await plain.put('x', Uint8List.fromList([1]));
      expect(() => plain.put('x', Uint8List.fromList([2]), ifMatch: info.etag),
          throwsA(isA<UnsupportedCondition>()));
      expect(await plain.get('x'), [1]);
    });

    test('If-Match can be switched off on its own', () async {
      final noIfMatch = MemoryObjectStore(supportsIfMatch: false);
      expect(noIfMatch.supportsConditionalWrites, isTrue);
      final info =
          await noIfMatch.put('x', Uint8List.fromList([1]), ifNoneMatch: true);
      expect(() => noIfMatch.put('x', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<PreconditionFailed>()));
      expect(
          () => noIfMatch.put('x', Uint8List.fromList([2]), ifMatch: info.etag),
          throwsA(isA<UnsupportedCondition>()));
      expect(await noIfMatch.get('x'), [1]);
      // Without a value of its own the flag follows supportsConditionalWrites.
      expect(MemoryObjectStore(supportsConditionalWrites: false).supportsIfMatch,
          isFalse);
      expect(MemoryObjectStore().supportsIfMatch, isTrue);
    });

    test('range beyond the object is not satisfiable', () async {
      await store.put('r', Uint8List.fromList([1, 2, 3]));
      expect(await store.get('r', start: 1, end: 1), [2]);
      expect(() => store.get('r', start: 3), throwsA(isA<StoreException>()));
    });

    test('onRequest can inject failures and callCounts records operations', () async {
      var fail = false;
      final s = MemoryObjectStore(onRequest: (op, key) {
        if (fail) throw StoreNetworkFailure('offline');
      });
      await s.put('a', Uint8List(1));
      fail = true;
      expect(() => s.get('a'), throwsA(isA<StoreNetworkFailure>()));
      expect(s.callCounts['put'], 1);
    });

    test('is a ServerClock at zero offset so the server-time purge path runs', () {
      final ObjectStore asStore = store;
      expect(asStore, isA<ServerClock>());
      expect(store.serverTimeOffsetMs, 0);
    });

    test('multipart tracks pending uploads and rejects foreign upload ids', () async {
      final id = await store.createMultipartUpload('m');
      expect(store.pendingUploads, 1);
      expect(() => store.uploadPart('other', id, 1, Uint8List(1)), throwsA(isA<StoreException>()));
      await store.abortMultipartUpload('m', id);
      expect(store.pendingUploads, 0);
    });
  });
}
