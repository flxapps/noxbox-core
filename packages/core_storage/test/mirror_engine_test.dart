import 'dart:convert';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

const _library = 'library-a';

Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

Uint8List _bundle({String library = _library, int generation = 1}) =>
    _bytes(jsonEncode({'libraryId': library, 'generation': generation}));

/// [count] files of four objects each, plus a bundle, one op and one snapshot.
Future<void> _seed(ObjectStore store, {int count = 40}) async {
  await store.put(kMirrorBundleKey, _bundle());
  await store.put('ops/dev/000000000001', _bytes('op 1'));
  await store.put('snapshots/h~dev/manifest', _bytes('snapshot'));
  for (var i = 0; i < count; i++) {
    for (final part in const ['original', 'thumb_s', 'thumb_l', 'meta']) {
      await store.put('files/f$i/$part', _bytes('$part of file $i'));
    }
  }
}

void main() {
  late MemoryObjectStore primary;
  late MemoryObjectStore mirror;
  late MemoryMirrorStateStore states;
  var now = DateTime.utc(2026, 11).millisecondsSinceEpoch;
  const day = 24 * 60 * 60 * 1000;

  MirrorEngine engine({ObjectStore? source, bool Function()? go}) =>
      MirrorEngine(
        source: source ?? primary,
        target: mirror,
        state: states,
        libraryId: _library,
        trustedBundle: _bundle(),
        holder: 'dev',
        shouldContinue: go,
        partSize: 16,
        nowMs: () => now,
      );

  Set<String> fileKeys(MemoryObjectStore s) =>
      s.objects.keys.where((k) => k.startsWith('files/')).toSet();

  setUp(() {
    primary = MemoryObjectStore();
    mirror = MemoryObjectStore();
    states = MemoryMirrorStateStore();
    now = DateTime.utc(2026, 11).millisecondsSinceEpoch;
  });

  group('a primary that looks empty never deletes anything', () {
    late Set<String> before;

    setUp(() async {
      await _seed(primary);
      expect((await engine().run()).outcome, MirrorOutcome.complete);
      before = fileKeys(mirror);
      expect(before, hasLength(160));
      now += 400 * day;
    });

    Future<void> expectNothingGone(ObjectStore source) async {
      for (var i = 0; i < 3; i++) {
        await engine(source: source).run();
        now += 400 * day;
      }
      expect(fileKeys(mirror), before);
      expect(mirror.callCounts['deleteMany'] ?? 0, 0);
      expect(mirror.objects[kMirrorBundleKey], isNotNull);
    }

    test('bucket emptied entirely', () async {
      await primary.deleteMany(primary.objects.keys.toList());
      await expectNothingGone(primary);
      expect((await states.load()).problem, MirrorProblem.sourceNoBundle);
    });

    test('files gone, bundle still there', () async {
      await primary.deleteMany(fileKeys(primary).toList());
      await expectNothingGone(primary);
      expect((await states.load()).hold, DeleteHold.primaryEmpty);
    });

    test('unreachable', () async {
      final down = MemoryObjectStore(
        onRequest: (op, key) => throw StoreNetworkFailure('offline'),
      );
      await expectNothingGone(down);
      expect((await states.load()).problem, MirrorProblem.sourceUnreachable);
    });

    test('listing fails after the bundle read worked', () async {
      final flaky = _ListFails(primary);
      await expectNothingGone(flaky);
      expect((await states.load()).problem, MirrorProblem.sourceListingBroken);
    });

    test('listing claims more pages and offers no way forward', () async {
      await expectNothingGone(_Truncated(primary));
      expect((await states.load()).problem, MirrorProblem.sourceListingBroken);
    });

    test('a primary holding another library', () async {
      await primary.put(kMirrorBundleKey, _bundle(library: 'library-b'));
      await primary.deleteMany(fileKeys(primary).toList());
      await expectNothingGone(primary);
      expect((await states.load()).problem, MirrorProblem.sourceOtherLibrary);
    });

    test('most of the files gone is held until confirmed', () async {
      final keys = fileKeys(primary).toList()..sort();
      await primary.deleteMany(keys.sublist(40));
      await expectNothingGone(primary);
      final state = await states.load();
      expect(state.hold, isNotNull);
      expect(state.pendingDeletes, isEmpty);
    });
  });

  test(
    'a real delete waits out the delay, a returning object is spared',
    () async {
      await _seed(primary);
      await engine().run();
      await primary.deleteMany(['files/f0/original', 'files/f1/original']);

      await engine().run();
      expect((await states.load()).pendingDeletes, hasLength(2));
      now += 29 * day;
      await engine().run();
      expect(mirror.objects, contains('files/f0/original'));

      await primary.put('files/f1/original', _bytes('original of file 1'));
      now += 2 * day;
      await engine().run();
      expect(mirror.objects, isNot(contains('files/f0/original')));
      expect(mirror.objects, contains('files/f1/original'));
      expect((await states.load()).pendingDeletes, isEmpty);
    },
  );

  test('ops and snapshots the primary dropped stay on the mirror', () async {
    await _seed(primary);
    await engine().run();
    await primary.deleteMany([
      'ops/dev/000000000001',
      'snapshots/h~dev/manifest',
    ]);
    await primary.put('ops/dev/000000000002', _bytes('op 2'));
    for (var i = 0; i < 3; i++) {
      await engine().run();
      now += 40 * day;
    }
    expect(mirror.objects, contains('ops/dev/000000000001'));
    expect(mirror.objects, contains('snapshots/h~dev/manifest'));
    expect(mirror.objects, contains('ops/dev/000000000002'));
    expect((await states.load()).hold, isNull);
  });

  test('a device writing to the mirror directly holds deletes', () async {
    await _seed(primary);
    await engine().run();
    await mirror.put('ops/other/000000000001', _bytes('elsewhere'));
    await primary.delete('files/f0/original');
    await engine().run();
    final state = await states.load();
    expect(state.hold, DeleteHold.foreignWriter);
    expect(state.pendingDeletes, isEmpty);
  });

  group('copy decision', () {
    ObjectInfo info(String key, int size, String? etag) =>
        ObjectInfo(key: key, size: size, etag: etag);
    const a = '"0cc175b9c0f1b6a831c399e269772661"';
    const b = '"92eb5ffee6ae2fec3ad71c777531578f"';

    test('missing is copied, equal is skipped', () {
      expect(decideCopy(info('ops/d/1', 1, a), null), CopyDecision.copy);
      expect(
        decideCopy(info('ops/d/1', 1, a), info('ops/d/1', 1, a)),
        CopyDecision.skip,
      );
    });

    test('an immutable key that differs is a conflict, never a copy', () {
      const key = 'files/f/original';
      expect(
        decideCopy(info(key, 2, a), info(key, 1, a)),
        CopyDecision.conflict,
      );
      expect(
        decideCopy(info(key, 1, a), info(key, 1, b), etagsComparable: true),
        CopyDecision.conflict,
      );
    });

    test('mutable keys are replaced', () {
      for (final key in ['files/f/meta', 'devices/d']) {
        expect(
          decideCopy(info(key, 2, a), info(key, 1, a)),
          CopyDecision.replace,
        );
      }
    });

    test('etags only count when both sides report body hashes', () {
      const key = 'files/f/original';
      expect(decideCopy(info(key, 1, a), info(key, 1, b)), CopyDecision.skip);
      expect(
        decideCopy(
          info(key, 1, '"abc-3"'),
          info(key, 1, '"def-4"'),
          etagsComparable: true,
        ),
        CopyDecision.skip,
      );
    });
  });

  test('an overwritten original does not spread to the mirror', () async {
    await _seed(primary);
    await engine().run();
    final good = mirror.objects['files/f0/original'];
    await primary.put('files/f0/original', _bytes('noise of another length'));
    await engine().run();
    expect(mirror.objects['files/f0/original'], good);
    expect((await states.load()).conflicts, 1);
  });

  test('a large object resumes at the part it stopped on', () async {
    final large = Uint8List.fromList(List.generate(100, (i) => i));
    await primary.put(kMirrorBundleKey, _bundle());
    await primary.put('files/f/original', large);

    var parts = 0;
    final stopping = await engine(
      source: _CountsParts(primary, () => parts++),
      go: () => parts < 3,
    ).run();
    expect(stopping.outcome, MirrorOutcome.partial);
    expect(mirror.objects, isNot(contains('files/f/original')));
    final saved = (await states.load()).multipart['files/f/original'];
    expect(saved, isNotNull);
    expect(saved!.parts, isNotEmpty);

    final uploadedBefore = mirror.callCounts['uploadPart']!;
    final done = await engine().run();
    expect(done.outcome, MirrorOutcome.complete);
    expect(mirror.objects['files/f/original'], large);
    expect(
      mirror.callCounts['uploadPart']! - uploadedBefore,
      7 - saved.parts.length,
    );
    expect((await states.load()).multipart, isEmpty);
  });

  test('a bundle goes up by generation, from the trusted copy only', () async {
    await _seed(primary);
    await engine().run();
    await primary.put(kMirrorBundleKey, _bundle(generation: 9));
    await engine().run();
    expect(
      BundleIdentity.parse(mirror.objects[kMirrorBundleKey]!).generation,
      1,
    );
    await MirrorEngine(
      source: primary,
      target: mirror,
      state: states,
      libraryId: _library,
      trustedBundle: _bundle(generation: 5),
      holder: 'dev',
      nowMs: () => now,
    ).run();
    expect(
      BundleIdentity.parse(mirror.objects[kMirrorBundleKey]!).generation,
      5,
    );
  });

  test('a target of another library is refused and left alone', () async {
    await _seed(primary);
    await mirror.put(kMirrorBundleKey, _bundle(library: 'library-b'));
    final report = await engine().run();
    expect(report.outcome, MirrorOutcome.failed);
    expect(report.state.problem, MirrorProblem.targetOtherLibrary);
    expect(fileKeys(mirror), isEmpty);
  });

  group('checkStoreCandidate', () {
    S3Config config(String host, String bucket) => S3Config(
      endpoint: Uri.parse('memory://$host'),
      region: 'x',
      bucket: bucket,
      accessKey: 'a',
      secretKey: 's',
    );
    final primaryConfig = config('one.example.com', 'library');

    Future<MirrorCheck> check(S3Config c, ObjectStore store) =>
        checkStoreCandidate(
          primaryConfig: primaryConfig,
          primary: primary,
          candidateConfig: c,
          candidate: store,
          libraryId: _library,
        );

    test('same bucket by name and by alias', () async {
      expect(
        (await check(primaryConfig, mirror)).rejection,
        MirrorRejection.sameBucket,
      );
      expect(
        (await check(config('two.example.net', 'x'), primary)).rejection,
        MirrorRejection.sameBucket,
      );
    });

    test('another library and stray objects', () async {
      final other = config('two.example.net', 'x');
      await mirror.put(kMirrorBundleKey, _bundle(library: 'library-b'));
      expect(
        (await check(other, mirror)).rejection,
        MirrorRejection.otherLibrary,
      );
      final stray = MemoryObjectStore();
      await stray.put('holiday.jpg', _bytes('x'));
      expect((await check(other, stray)).rejection, MirrorRejection.notEmpty);
    });

    test(
      'empty is fine, this library is fine, same provider is noted',
      () async {
        final empty = await check(config('two.example.net', 'x'), mirror);
        expect(empty.ok, isTrue);
        expect(empty.sameProvider, isFalse);
        expect(mirror.objects, isEmpty);

        await mirror.put(kMirrorBundleKey, _bundle());
        final held = await check(config('three.example.com', 'x'), mirror);
        expect(held.ok, isTrue);
        expect(held.holdsLibrary, isTrue);
        expect(held.sameProvider, isTrue);
      },
    );
  });

  group('FallbackReadStore', () {
    late MemoryObjectStore mirrorSide;
    var down = false;
    var fallbacks = 0;
    late FallbackReadStore store;

    setUp(() async {
      down = false;
      fallbacks = 0;
      mirrorSide = MemoryObjectStore();
      final primarySide = MemoryObjectStore(
        onRequest: (op, key) {
          if (down) throw StoreNetworkFailure('offline');
        },
      );
      await primarySide.put('a', _bytes('from primary'));
      await primarySide.put('both', _bytes('primary copy'));
      await mirrorSide.put('both', _bytes('primary copy'));
      await mirrorSide.put('only-mirror', _bytes('from mirror'));
      store = FallbackReadStore(primarySide, [
        mirrorSide,
      ], onFallback: () => fallbacks++);
    });

    test('a missing object and an outage move on, nothing else', () async {
      expect(utf8.decode(await store.get('a')), 'from primary');
      expect(fallbacks, 0);
      expect(utf8.decode(await store.get('only-mirror')), 'from mirror');
      expect(fallbacks, 1);
      expect(() => store.get('nowhere'), throwsA(isA<ObjectNotFound>()));

      down = true;
      expect(utf8.decode(await store.get('both')), 'primary copy');
      expect(fallbacks, 2);
    });

    test('writes never reach a mirror', () async {
      down = true;
      await expectLater(
        store.put('new', _bytes('x')),
        throwsA(isA<StoreNetworkFailure>()),
      );
      expect(mirrorSide.objects, isNot(contains('new')));
    });
  });
}

/// Forwards to [inner]; `list` is the one thing subclasses change.
class _Forward implements ObjectStore {
  _Forward(this.inner);

  final ObjectStore inner;

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  }) => inner.put(key, bytes, ifNoneMatch: ifNoneMatch, ifMatch: ifMatch);

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) => inner.copy(fromKey, toKey, size: size, publicRead: publicRead);

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) =>
      inner.get(key, start: start, end: end);

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) =>
      inner.getWithInfo(key, start: start, end: end);

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) =>
      inner.getStream(key, start: start, end: end);

  @override
  Future<ObjectInfo?> head(String key) => inner.head(key);

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) => inner.list(
    prefix: prefix,
    startAfter: startAfter,
    maxKeys: maxKeys,
    delimiter: delimiter,
  );

  @override
  Future<void> delete(String key) => inner.delete(key);

  @override
  Future<void> deleteMany(List<String> keys) => inner.deleteMany(keys);

  @override
  Future<String> createMultipartUpload(String key) =>
      inner.createMultipartUpload(key);

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) => inner.uploadPart(key, uploadId, partNumber, bytes);

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) => inner.completeMultipartUpload(key, uploadId, parts);

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) =>
      inner.abortMultipartUpload(key, uploadId);
}

class _ListFails extends _Forward {
  _ListFails(super.inner);

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) async => throw StoreUnavailable('listing down', statusCode: 503);
}

class _Truncated extends _Forward {
  _Truncated(super.inner);

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) async {
    if (delimiter != null) {
      return inner.list(prefix: prefix, delimiter: delimiter);
    }
    return const ListPage(objects: [], isTruncated: true);
  }
}

class _CountsParts extends _Forward {
  _CountsParts(super.inner, this.onRangedRead);

  final void Function() onRangedRead;

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) {
    if (start != null) onRangedRead();
    return inner.getWithInfo(key, start: start, end: end);
  }
}
