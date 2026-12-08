@Timeout(Duration(minutes: 45))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:core_crypto/testing.dart';
import 'package:core_links/core_links.dart';
import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

/// A shared link end to end on a real S3 bucket used for nothing else: the
/// probe the app's "Test this bucket" runs, the page, its worker and the
/// numbered forwarders, a link with one encrypted item, a visitor with no
/// credentials, the withdrawal. Once with what the probe finds, once more
/// through the bucket policy the dialog offers, which then comes off again.
/// Skipped unless the `NOXBOX_LIVE_S3_*` variables of the storage package's
/// live test are set.
///
/// The bucket is refused before anything is written when it holds a key bundle
/// or anything outside what the live suites leave. The files the link copies
/// sit under `live/run-<random>/` instead of `files/`, through a store that
/// moves only that prefix, so the copies are still real `CopyObject`s inside
/// the bucket. At the end everything this run wrote is gone and the bucket
/// policy is what it was before. Nothing printed names the bucket, an address,
/// a key or the link.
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

  group('links live', skip: enabled ? false : 'no live S3 bucket configured', () {
    late SodiumSumo sodium;
    late LinkCrypto crypto;
    late S3ObjectStore s3;
    late _RunStore store;
    late String run;
    late Set<String> linksBefore;
    late String? policyBefore;
    var guarded = false;
    final linkIds = <String>[];

    const fileId = 'live-file-1';
    late SecureKey fileKey;
    late Uint8List thumbS;
    late Uint8List thumbL;
    late Uint8List original;
    late Uint8List sealedS;
    late Uint8List sealedL;
    late Uint8List sealedOriginal;
    late Uint8List pageAsset;
    late Uint8List workerAsset;

    setUpAll(() async {
      sodium = loadSodiumForTests();
      crypto = LinkCrypto(sodium);
      s3 = S3ObjectStore(
        S3Config(
          endpoint: Uri.parse(v('NOXBOX_LIVE_S3_ENDPOINT')),
          region: v('NOXBOX_LIVE_S3_REGION'),
          bucket: v('NOXBOX_LIVE_S3_BUCKET'),
          accessKey: v('NOXBOX_LIVE_S3_ACCESS_KEY'),
          secretKey: v('NOXBOX_LIVE_S3_SECRET_KEY'),
          pathStyle: v('NOXBOX_LIVE_S3_PATH_STYLE') == '1' ? true : null,
        ),
      );
      // A library bucket always holds its key bundle; a test bucket holds at
      // most what the live suites leave under their own prefixes.
      expect(
        await s3.head('keys/bundle.v1'),
        isNull,
        reason: 'this bucket holds a library; the suite will not touch it',
      );
      var foreign = 0;
      await for (final o in s3.listAll(prefix: '')) {
        if (!_allowed.any(o.key.startsWith)) foreign++;
        if (foreign > 0) break;
      }
      expect(
        foreign,
        0,
        reason: 'this bucket holds other objects; use an empty one',
      );
      guarded = true;

      run = 'live/run-${_hex(Random.secure(), 8)}/';
      store = _RunStore(s3, run);
      linksBefore = {
        await for (final o in s3.listAll(prefix: kPublicPrefix)) o.key,
      };
      policyBefore = await s3.getBucketPolicy();
      stdout.writeln(
        'before: ${linksBefore.length} objects under links/, '
        'bucket policy ${policyBefore == null ? 'none' : 'present'}',
      );
      // A policy removed shortly before, by an earlier run, can still open
      // links/ on some of the provider's servers. Without one, an object under
      // links/ has to be refused everywhere before the ACL path means anything.
      if (policyBefore == null) {
        final marker = '${kPublicPrefix}live-${run.split('/')[1]}-quiet';
        await s3.put(marker, Uint8List.fromList(utf8.encode('quiet check')));
        final quiet = await _settle(
          [
            for (final b in s3.publicBases)
              b.replace(path: '${b.path}/$marker'),
          ],
          open: false,
          budget: _policyWait,
          rounds: 10,
        );
        await s3.delete(marker);
        stdout.writeln('links/ refused everywhere first: ${quiet.describe()}');
        expect(quiet.settled, isTrue, reason: 'a removed policy still opens');
      }

      pageAsset = await File('../../assets/link_viewer/viewer.html')
          .readAsBytes();
      workerAsset = await File('../../assets/link_viewer/viewer-sw.js')
          .readAsBytes();

      // The app's own objects for one file, under the run prefix.
      fileKey = Keys.random(sodium);
      final rnd = Random.secure();
      thumbS = _bytes(rnd, 2 * 1024);
      thumbL = _bytes(rnd, 40 * 1024);
      original = _bytes(rnd, 300 * 1024);
      sealedS = BlobCrypto.seal(
        sodium,
        thumbS,
        fileKey,
        ad: linkSourceKey(fileId, LinkSlot.thumbS),
      );
      sealedL = BlobCrypto.seal(
        sodium,
        thumbL,
        fileKey,
        ad: linkSourceKey(fileId, LinkSlot.thumbL),
      );
      sealedOriginal = await _collect(
        ChunkedFileCrypto.encrypt(sodium, Stream.value(original), fileKey),
      );
      await store.put(linkSourceKey(fileId, LinkSlot.thumbS), sealedS);
      await store.put(linkSourceKey(fileId, LinkSlot.thumbL), sealedL);
      await store.put(linkSourceKey(fileId, LinkSlot.original), sealedOriginal);
    });

    tearDownAll(() async {
      if (!guarded) {
        s3.close();
        return;
      }
      // Whatever this run left, also after a failure: the links, the pages,
      // probe leftovers and the copied files' sources. What was under links/
      // before stays.
      final doomed = <String>[];
      await for (final o in s3.listAll(prefix: kPublicPrefix)) {
        if (!linksBefore.contains(o.key)) doomed.add(o.key);
      }
      await for (final o in s3.listAll(prefix: run)) {
        doomed.add(o.key);
      }
      await for (final o in s3.listAll(prefix: 'inbox/')) {
        if (o.key.startsWith('inbox/probe-') ||
            linkIds.any((id) => o.key.startsWith(linkInboxPrefix(id)))) {
          doomed.add(o.key);
        }
      }
      if (doomed.isNotEmpty) await s3.deleteMany(doomed);
      stdout.writeln('removed at the end: ${doomed.length} objects');

      final now = await s3.getBucketPolicy();
      if (policyBefore == null) {
        if (now != null) await s3.deleteBucketPolicy();
      } else if (!_samePolicy(now, policyBefore)) {
        await s3.putBucketPolicy(policyBefore!);
      }
      final after = await s3.getBucketPolicy();
      final restored = policyBefore == null
          ? after == null
          : _samePolicy(after, policyBefore);
      final linksAfter = {
        await for (final o in s3.listAll(prefix: kPublicPrefix)) o.key,
      };
      var runLeft = 0;
      await for (final _ in s3.listAll(prefix: run)) {
        runLeft++;
      }
      stdout.writeln(
        'after: ${linksAfter.length} objects under links/ '
        '(${linksAfter.difference(linksBefore).length} new), '
        '$runLeft under the run prefix, bucket policy '
        '${after == null ? 'none' : 'present'}, as before: $restored',
      );
      s3.close();
      expect(restored, isTrue, reason: 'the bucket policy was not restored');
      expect(linksAfter.difference(linksBefore), isEmpty);
      expect(runLeft, 0);
    });

    /// What the app does from the page to the withdrawal, then what a visitor
    /// sees at each step.
    Future<void> flow(LinkAccess access) async {
      stdout.writeln(
        'access: mode ${access.mode.name}, part copy ${access.partCopy}, '
        'page uploads ${access.postUpload}, base '
        '${access.base.startsWith('https://') ? 'https' : 'not https'}',
      );
      final records = _Records();
      final engine = LinkEngine(
        store: store,
        crypto: crypto,
        library: _Library(crypto, fileKey, sealedS, sealedL, sealedOriginal),
        records: records,
      );

      // `_ensurePages`, then `create`.
      await engine.publishViewer(pageAsset, workerAsset, access);
      final known = access.withPages(kLinkViewerVersion);
      stdout.writeln(
        'published: page ${pageAsset.length} bytes, worker '
        '${workerAsset.length} bytes, $kLinkViewerVersion forwarders',
      );
      final made = LinkConfig(
        id: crypto.newLinkId(),
        linkKey: crypto.randomKey(),
        nameKey: crypto.randomKey(),
        title: 'Live test',
        kind: LinkKind.selection,
        createdMs: DateTime.now().millisecondsSinceEpoch,
        originals: true,
        viewer: kLinkViewerVersion,
        fileIds: const [fileId],
      );
      linkIds.add(made.id);
      await records.saveConfig(made);
      final outcome = await engine.reconcile(made, known, force: true);
      stdout.writeln(
        'reconciled: ${outcome.count} item, ${outcome.bytes} bytes, wrote '
        '${outcome.wrote}, originals skipped ${outcome.originalsSkipped}',
      );
      expect(outcome.count, 1);
      expect(outcome.wrote, isTrue);
      expect(outcome.originalsSkipped, 0);

      // What "Test this bucket" asks of each live link.
      final check = await LinkChecker(s3, s3, crypto).check(made, known);
      stdout.writeln(
        'link check: ok ${check.ok}, page ${check.pageOk}, fresh '
        '${check.pageFresh}, manifest ${check.manifestOk}, preview '
        '${check.previewOk}, items ${check.items}'
        '${check.problem == null ? '' : ', problem ${check.problem!.name} ${check.code}'}',
      );
      expect(check.ok, isTrue);
      expect(check.pageFresh, isTrue, reason: 'Cache-Control was not kept');

      // What the app hands out, exactly as `urlOf` builds it.
      final url = Uri.parse(
        '${known.base}/${linkPageKeyOf(made.viewer)}#${made.fragment.encode()}',
      );
      expect(url.scheme, 'https');
      final fragment = LinkFragment.parse(url.fragment);
      final page = url.removeFragment();
      final visitor = HttpClient();
      try {
        final html = await _get(visitor, page);
        _report('page', html);
        expect(html.status, 200);
        expect(servedAsPage(html.headers), isTrue);
        expect(html.headers['cache-control'], contains(kLinkPageCacheControl));
        expect(_same(html.bytes, pageAsset), isTrue, reason: 'page differs');

        // The page's base is its own folder, as `new URL('.', location.href)`.
        final worker = await _get(visitor, page.resolve('viewer-sw.js'));
        _report('worker', worker);
        expect(worker.status, 200);
        expect(worker.headers['content-type'], contains('javascript'));
        expect(
          worker.headers['cache-control'],
          contains(kLinkPageCacheControl),
        );
        expect(_same(worker.bytes, workerAsset), isTrue);

        for (final n in [1, kLinkLastNumberedPage, kLinkViewerVersion]) {
          final forward = await _get(
            visitor,
            page.resolve(linkViewerKey(n).substring(kPublicPrefix.length)),
          );
          _report('forwarder $n', forward);
          expect(forward.status, 200);
          expect(servedAsPage(forward.headers), isTrue);
          expect(
            forward.headers['cache-control'],
            contains(kLinkPageCacheControl),
          );
          expect(utf8.decode(forward.bytes), kLinkPageForward);
        }

        final sealed = await _get(
          visitor,
          page.resolve('${fragment.linkId}/manifest'),
        );
        _report('manifest', sealed);
        expect(sealed.status, 200);
        final manifest = LinkManifest.fromJson(
          Map<String, dynamic>.from(
            jsonDecode(
              crypto.openManifest(
                sealed.bytes,
                fragment.linkKey!,
                fragment.linkId,
              ),
            ) as Map,
          ),
        );
        expect(manifest.items, hasLength(1));
        final item = manifest.items.single;
        final linkKey = Keys.fromBytes(sodium, fragment.linkKey!);
        final key = KeyWrap.unwrap(sodium, item.wrappedKey, linkKey);
        linkKey.dispose();
        try {
          Future<Uint8List> fetch(String label, String? name) async {
            expect(name, isNotNull, reason: '$label is not in the manifest');
            final got = await _get(
              visitor,
              page.resolve('${fragment.linkId}/$name'),
            );
            _report(label, got);
            expect(got.status, 200);
            return got.bytes;
          }

          final s = BlobCrypto.open(
            sodium,
            await fetch('thumb_s', item.thumbS),
            key,
            ad: 'files/${item.fileId}/thumb_s',
          );
          final l = BlobCrypto.open(
            sodium,
            await fetch('thumb_l', item.thumbL),
            key,
            ad: 'files/${item.fileId}/thumb_l',
          );
          final o = await _collect(
            ChunkedFileCrypto.decrypt(
              sodium,
              Stream.value(await fetch('original', item.original)),
              key,
            ),
          );
          expect(_same(s, thumbS), isTrue, reason: 'thumb_s differs');
          expect(_same(l, thumbL), isTrue, reason: 'thumb_l differs');
          expect(_same(o, original), isTrue, reason: 'original differs');
          stdout.writeln('item decrypts with the key from the link: yes');
        } finally {
          key.dispose();
        }

        // Nothing outside links/ and no listing, without credentials.
        final base = Uri.parse(known.base);
        final outside = await _get(
          visitor,
          base.replace(
            path:
                '${base.path}/${store.mapped(linkSourceKey(fileId, LinkSlot.thumbS))}',
          ),
        );
        _report('outside links/', outside);
        expect(outside.status, isNot(inInclusiveRange(200, 299)));
        final listing = await _get(
          visitor,
          base.replace(
            path: base.path.isEmpty ? '/' : '${base.path}/',
            queryParameters: {'list-type': '2', 'prefix': kPublicPrefix},
          ),
        );
        _report('listing', listing);
        expect(listing.status, isNot(inInclusiveRange(200, 299)));

        // Withdrawn: the manifest and every copy go, the page stays for
        // other links.
        await engine.withdraw(made.id);
        expect(records.state, LinkState.gone);
        var left = 0;
        await for (final _ in s3.listAll(prefix: linkPrefixOf(made.id))) {
          left++;
        }
        expect(left, 0);
        final gone = await _get(visitor, page.resolve('${made.id}/manifest'));
        _report('manifest after withdrawal', gone);
        expect(gone.status, isNot(inInclusiveRange(200, 299)));
        final thumb = await _get(
          visitor,
          page.resolve('${made.id}/${item.thumbS}'),
        );
        _report('thumb_s after withdrawal', thumb);
        expect(thumb.status, isNot(inInclusiveRange(200, 299)));
        final stays = await _get(visitor, page);
        _report('page after withdrawal', stays);
        expect(stays.status, 200);
      } finally {
        visitor.close(force: true);
      }
    }

    test('a link works with what the bucket test finds', () async {
      final prober = LinkAccessProber(s3, s3);
      var result = await prober.probe();
      stdout.writeln('probe: ${_describe(result)}');
      if (result is LinkProbeNeedsPolicy) {
        // The dialog shows the policy, applies it on a yes and tests again.
        expect(result.policy, contains(kLinkPolicySid));
        result = await prober.applyPolicy(result);
        stdout.writeln('policy applied: ${_describe(result)}');
        if (result is LinkProbeReady) {
          result = await prober.probe();
          stdout.writeln('probe again: ${_describe(result)}');
        }
      }
      expect(result, isA<LinkProbeReady>(), reason: 'links cannot work here');
      await flow((result as LinkProbeReady).access);
    });

    test('a link works through the bucket policy, which comes off again', () async {
      final prober = LinkAccessProber(s3, s3);
      // What the dialog offers when a check finds links refused.
      final offer = await prober.policyOffer();
      stdout.writeln('offer: ${_describe(offer)}');
      expect(offer, isA<LinkProbeNeedsPolicy>());
      final asked = offer as LinkProbeNeedsPolicy;
      final statement = (jsonDecode(asked.policy) as Map)['Statement'] as List;
      final ours = statement
          .whereType<Map>()
          .where((s) => s['Sid'] == kLinkPolicySid)
          .single;
      expect(ours['Action'], 's3:GetObject');
      expect(ours['Resource'], endsWith('/$kPublicPrefix*'));

      // A provider may take a while to apply a policy on every server it has,
      // and answer either way meanwhile. One object written without an ACL
      // says when every answer agrees.
      final marker = '${kPublicPrefix}live-${run.split('/')[1]}-policy';
      await s3.put(marker, Uint8List.fromList(utf8.encode('policy check')));
      final bases = [
        for (final b in s3.publicBases) b.replace(path: '${b.path}/$marker'),
      ];

      final applied = await prober.applyPolicy(asked);
      stdout.writeln('policy applied: ${_describe(applied)}');
      expect(applied, anyOf(isA<LinkProbeReady>(), isA<LinkProbePending>()));
      expect(await s3.getBucketPolicy(), contains(kLinkPolicySid));
      final on = await _settle(bases, open: true, budget: _policyWait);
      stdout.writeln('policy everywhere: ${on.describe()}');
      if (!on.settled) {
        markTestSkipped(
          'the provider served links/ through the new policy on only some '
          'requests for ${_policyWait.inSeconds} s',
        );
        return;
      }
      // With the policy on, the probe finds it before trying an ACL.
      final again = await prober.probe();
      stdout.writeln('probe again: ${_describe(again)}');
      expect(again, isA<LinkProbeReady>());
      final access = (again as LinkProbeReady).access;
      expect(access.mode, LinkAccessMode.policy);
      await flow(access);

      // Take it back, as the dialog's button does: what was written without an
      // ACL under the policy stops being readable, once every server agrees.
      await prober.takeBackPolicy();
      final left = await s3.getBucketPolicy();
      stdout.writeln(
        'policy taken back: ${left == null ? 'none left' : 'other statements left'}',
      );
      expect(left == null || !left.contains(kLinkPolicySid), isTrue);
      final off = await _settle(bases, open: false, budget: _policyWait);
      stdout.writeln('policy gone everywhere: ${off.describe()}');
      if (!off.settled) {
        stdout.writeln(
          'finding: links/ stayed readable on some requests '
          '${_policyWait.inSeconds} s after the policy came off',
        );
      }
    });
  });
}

/// Prefixes the live suites write under. Anything else means the bucket is
/// used for something, and nothing here touches it.
const _allowed = ['contract/', 'probe/', 'live/', 'links/'];

String _describe(LinkProbeResult r) => switch (r) {
  LinkProbeReady(:final access) => 'ready (${access.mode.name})',
  LinkProbeNeedsPolicy(:final alreadyThere) =>
    'needs the policy${alreadyThere ? ', which is there already' : ''}',
  LinkProbePending() => 'policy pending',
  LinkProbeRefused(:final reason, :final details) =>
    'refused: ${reason.name}${details == null ? '' : ' ($details)'}',
};

/// How long the policy test waits for a provider to apply a policy or its
/// removal everywhere. `NOXBOX_LIVE_POLICY_WAIT_S` sets it.
final Duration _policyWait = Duration(
  seconds:
      int.tryParse(Platform.environment['NOXBOX_LIVE_POLICY_WAIT_S'] ?? '') ??
      180,
);

class _Settled {
  const _Settled(this.settled, this.seconds, this.wanted, this.answers);

  final bool settled;
  final int seconds;

  /// Answers that were already the wanted one, of [answers].
  final int wanted;
  final int answers;

  String describe() =>
      '${settled ? 'yes' : 'no'} after $seconds s, $wanted of $answers '
      'answers as wanted';
}

/// Asks every [urls] without credentials every 3 s until [rounds] rounds in a
/// row all come back readable ([open]) or all refused, or [budget] is over.
Future<_Settled> _settle(
  List<Uri> urls, {
  required bool open,
  required Duration budget,
  int rounds = 40,
}) async {
  final client = HttpClient();
  final started = DateTime.now();
  var streak = 0;
  var wanted = 0;
  var answers = 0;
  try {
    while (true) {
      var all = true;
      for (final url in urls) {
        final got = await _get(client, url, quiet: true);
        final ok = open ? got.status == 200 : got.status == 403;
        answers++;
        if (ok) wanted++;
        all = all && ok;
      }
      streak = all ? streak + 1 : 0;
      final seconds = DateTime.now().difference(started).inSeconds;
      if (streak >= rounds) return _Settled(true, seconds, wanted, answers);
      if (seconds >= budget.inSeconds) {
        return _Settled(false, seconds, wanted, answers);
      }
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  } finally {
    client.close(force: true);
  }
}

bool _samePolicy(String? a, String? b) {
  if (a == null || b == null) return a == b;
  try {
    return jsonEncode(jsonDecode(a)) == jsonEncode(jsonDecode(b));
  } on FormatException {
    return a == b;
  }
}

class _Got {
  const _Got(this.status, this.headers, this.bytes);

  /// Zero when no answer came.
  final int status;
  final Map<String, String> headers;
  final Uint8List bytes;
}

/// A GET with nothing but the URL: no credentials, no cookies, no redirects.
Future<_Got> _get(HttpClient client, Uri url, {bool quiet = false}) async {
  try {
    final req = await client.getUrl(url);
    req.followRedirects = false;
    final res = await req.close();
    final bytes = await res.fold<BytesBuilder>(
      BytesBuilder(copy: false),
      (b, chunk) => b..add(chunk),
    );
    final headers = <String, String>{};
    res.headers.forEach((name, values) => headers[name] = values.join(', '));
    return _Got(res.statusCode, headers, bytes.takeBytes());
  } on Exception catch (e) {
    if (!quiet) stdout.writeln('GET failed: ${e.runtimeType}');
    return _Got(0, const {}, Uint8List(0));
  }
}

void _report(String what, _Got got) => stdout.writeln(
  '$what: ${got.status}, ${got.bytes.length} bytes, content-type '
  '${got.headers['content-type'] ?? '-'}, cache-control '
  '${got.headers['cache-control'] ?? '-'}',
);

Uint8List _bytes(Random rnd, int n) =>
    Uint8List.fromList(List.generate(n, (_) => rnd.nextInt(256)));

String _hex(Random rnd, int bytes) => List.generate(
  bytes,
  (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

Future<Uint8List> _collect(Stream<List<int>> s) async {
  final b = BytesBuilder(copy: false);
  await for (final chunk in s) {
    b.add(chunk);
  }
  return b.takeBytes();
}

class _Library implements LinkLibrary {
  _Library(this.crypto, this.fileKey, this.s, this.l, this.o);

  final LinkCrypto crypto;
  final SecureKey fileKey;
  final Uint8List s;
  final Uint8List l;
  final Uint8List o;

  @override
  Future<LinkContent> contentOf(LinkConfig config) async => LinkContent(
    [LinkSection(null, config.fileIds)],
    {
      for (final id in config.fileIds)
        id: LinkFile(
          id: id,
          kind: 'image',
          mime: 'image/jpeg',
          fileName: 'live.jpg',
          captureMs: 1700000000000,
          width: 64,
          height: 48,
          sizeBytes: o.length,
          thumbSBytes: s.length,
          thumbLBytes: l.length,
          originalBytes: o.length,
        ),
    },
  );

  @override
  Future<Wrapped?> wrapFileKey(String fileId, Uint8List linkKey) async =>
      crypto.wrapFileKey(fileKey, linkKey);
}

class _Records implements LinkRecords {
  LinkConfig? config;
  LinkState state = LinkState.live;
  String? digest;

  @override
  Future<List<LinkRecord>> all() async => [
    if (config != null && state != LinkState.gone) LinkRecord(config!, state),
  ];
  @override
  Future<LinkRecord?> byId(String id) async =>
      config?.id == id && state != LinkState.gone
      ? LinkRecord(config!, state)
      : null;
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
  Future<String?> digestOf(String id) async => digest;
  @override
  Future<void> saveDigest(String id, String d) async => digest = d;
  @override
  Future<int?> addUntilOf(String id) async => null;
  @override
  Future<void> saveAddUntil(String id, int? untilMs) async {}
  @override
  Future<int> addWaitingOf(String id) async => 0;
}

/// [inner] with the library's `files/` moved under [run], so a link's copies
/// have real sources in the bucket without the bucket holding anything that
/// looks like a library. Every other key goes through as it is.
class _RunStore
    implements ObjectStore, PublicAccessHolder, ServerClock, MultipartLister {
  _RunStore(this.inner, this.run);

  final S3ObjectStore inner;
  final String run;

  static const _files = 'files/';

  String mapped(String key) => key.startsWith(_files) ? '$run$key' : key;

  String _back(String key) =>
      key.startsWith('$run$_files') ? key.substring(run.length) : key;

  ObjectInfo _info(ObjectInfo i) => ObjectInfo(
    key: _back(i.key),
    size: i.size,
    etag: i.etag,
    lastModified: i.lastModified,
  );

  @override
  PublicAccess get publicAccess => inner;

  @override
  int? get serverTimeOffsetMs => inner.serverTimeOffsetMs;

  @override
  Future<ObjectInfo> put(
    String key,
    Uint8List bytes, {
    bool ifNoneMatch = false,
    String? ifMatch,
    String contentType = 'application/octet-stream',
    bool publicRead = false,
  }) async => _info(
    await inner.put(
      mapped(key),
      bytes,
      ifNoneMatch: ifNoneMatch,
      ifMatch: ifMatch,
      contentType: contentType,
      publicRead: publicRead,
    ),
  );

  @override
  Future<ObjectInfo> copy(
    String fromKey,
    String toKey, {
    int? size,
    bool publicRead = false,
  }) async => _info(
    await inner.copy(
      mapped(fromKey),
      mapped(toKey),
      size: size,
      publicRead: publicRead,
    ),
  );

  @override
  Future<Uint8List> get(String key, {int? start, int? end}) =>
      inner.get(mapped(key), start: start, end: end);

  @override
  Future<ObjectData> getWithInfo(String key, {int? start, int? end}) async {
    final d = await inner.getWithInfo(mapped(key), start: start, end: end);
    return ObjectData(bytes: d.bytes, info: _info(d.info));
  }

  @override
  Future<Stream<List<int>>> getStream(String key, {int? start, int? end}) =>
      inner.getStream(mapped(key), start: start, end: end);

  @override
  Future<ObjectInfo?> head(String key) async {
    final i = await inner.head(mapped(key));
    return i == null ? null : _info(i);
  }

  @override
  Future<ListPage> list({
    required String prefix,
    String? startAfter,
    int maxKeys = 1000,
    String? delimiter,
  }) async {
    final page = await inner.list(
      prefix: mapped(prefix),
      startAfter: startAfter == null ? null : mapped(startAfter),
      maxKeys: maxKeys,
      delimiter: delimiter,
    );
    return ListPage(
      objects: [for (final o in page.objects) _info(o)],
      commonPrefixes: [for (final p in page.commonPrefixes) _back(p)],
      isTruncated: page.isTruncated,
      nextStartAfter: page.nextStartAfter == null
          ? null
          : _back(page.nextStartAfter!),
    );
  }

  @override
  Future<void> delete(String key) => inner.delete(mapped(key));

  @override
  Future<void> deleteMany(List<String> keys) =>
      inner.deleteMany([for (final k in keys) mapped(k)]);

  @override
  Future<String> createMultipartUpload(String key) =>
      inner.createMultipartUpload(mapped(key));

  @override
  Future<PartEtag> uploadPart(
    String key,
    String uploadId,
    int partNumber,
    Uint8List bytes,
  ) => inner.uploadPart(mapped(key), uploadId, partNumber, bytes);

  @override
  Future<ObjectInfo> completeMultipartUpload(
    String key,
    String uploadId,
    List<PartEtag> parts,
  ) async =>
      _info(await inner.completeMultipartUpload(mapped(key), uploadId, parts));

  @override
  Future<void> abortMultipartUpload(String key, String uploadId) =>
      inner.abortMultipartUpload(mapped(key), uploadId);

  @override
  Stream<PendingMultipart> listMultipartUploads({required String prefix}) =>
      inner
          .listMultipartUploads(prefix: mapped(prefix))
          .map(
            (u) => PendingMultipart(
              key: _back(u.key),
              uploadId: u.uploadId,
              initiated: u.initiated,
            ),
          );
}
