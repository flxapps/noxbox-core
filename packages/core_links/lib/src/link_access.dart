import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';

import 'link_format.dart' show linkUploadUrl;

/// How this bucket's objects under `links/` become readable without credentials.
enum LinkAccessMode {
  /// Each object carries `x-amz-acl: public-read`. No bucket-wide change.
  acl,

  /// A bucket policy grants `s3:GetObject` on `links/*`, which objects need
  /// nothing further for.
  policy,
}

/// What the probe found, remembered per bucket so it runs once.
class LinkAccess {
  const LinkAccess({
    required this.mode,
    required this.base,
    required this.probedMs,
    this.partCopy,
    this.postUpload,
    this.pages = 0,
  });

  /// Null on a value this build cannot read, which makes the probe run again.
  static LinkAccess? fromJson(Map<String, dynamic> j) {
    final mode = switch (j['mode']) {
      'acl' => LinkAccessMode.acl,
      'policy' => LinkAccessMode.policy,
      _ => null,
    };
    final base = j['base'];
    if (mode == null || base is! String) return null;
    return LinkAccess(
      mode: mode,
      base: base,
      probedMs: (j['probedMs'] as num?)?.toInt() ?? 0,
      partCopy: j['partCopy'] as bool?,
      postUpload: j['postUpload'] is bool ? j['postUpload'] as bool : null,
      pages: j['pages'] is int ? j['pages'] as int : 0,
    );
  }

  final LinkAccessMode mode;

  /// The bucket's public address, no trailing slash.
  final String base;
  final int probedMs;

  /// Whether a test of `UploadPartCopy` went through, null when never tried. An
  /// original of 5 GiB or more depends on it.
  final bool? partCopy;

  /// Whether a page without credentials could upload into `inbox/` with a signed
  /// form, which adding photos to a link needs. Null when never tried.
  final bool? postUpload;

  /// The page version this bucket was last given under every older name too.
  /// A probe starts it at 0, so a test of the bucket also writes the pages anew.
  final int pages;

  bool get publicRead => mode == LinkAccessMode.acl;

  LinkAccess withPages(int pages) => LinkAccess(
    mode: mode,
    base: base,
    probedMs: probedMs,
    partCopy: partCopy,
    postUpload: postUpload,
    pages: pages,
  );

  Map<String, dynamic> toJson() => {
    'v': 1,
    'mode': mode.name,
    'base': base,
    'probedMs': probedMs,
    'partCopy': ?partCopy,
    'postUpload': ?postUpload,
    if (pages > 0) 'pages': pages,
  };
}

/// Why a provider cannot serve links.
enum LinkRefusal {
  /// Neither an ACL nor the policy made a test object readable.
  noPublicAccess,

  /// A test object is readable but HTML does not come back as a page.
  htmlNotInline,

  /// The provider does not do `CopyObject` in the way links need.
  noCopy,

  /// Anyone can list this bucket, so link ids would be there for the reading.
  anonymousList,

  /// Anyone can read objects outside `links/`, so the bucket is public already.
  bucketOpen,
}

sealed class LinkProbeResult {
  const LinkProbeResult();
}

/// Links work. Nothing further to do.
class LinkProbeReady extends LinkProbeResult {
  const LinkProbeReady(this.access);

  final LinkAccess access;
}

/// ACLs did nothing here, and the bucket policy may work. It is shown to the
/// person and applied only after they say so.
class LinkProbeNeedsPolicy extends LinkProbeResult {
  const LinkProbeNeedsPolicy({required this.policy, required this.previous});

  /// What would be written: any statements already there, plus the one for
  /// `links/*`.
  final String policy;

  /// What the bucket holds now, to put back if the new one does not help.
  final String? previous;

  /// The links statement is on the bucket already and did not do it.
  bool get alreadyThere => previous?.contains(kLinkPolicySid) ?? false;
}

/// The provider took the policy and a test object still cannot be read. Some
/// providers need minutes to apply it, so it stays until the person takes it back
/// or the next test finds it working.
class LinkProbePending extends LinkProbeResult {
  const LinkProbePending();
}

class LinkProbeRefused extends LinkProbeResult {
  const LinkProbeRefused(this.reason, {this.details});

  final LinkRefusal reason;

  /// The provider's own error code when there was one.
  final String? details;
}

const String kLinkPolicySid = 'ObscuraPublicLinks';

/// Whether what came back for a page opens in a browser instead of downloading.
bool servedAsPage(Map<String, String> headers) {
  final type = (headers['content-type'] ?? '').toLowerCase();
  final disposition = (headers['content-disposition'] ?? '').toLowerCase();
  final csp = (headers['content-security-policy'] ?? '').toLowerCase();
  return type.startsWith('text/html') &&
      !disposition.startsWith('attachment') &&
      !csp.contains('sandbox');
}

/// The only statement the app ever adds to a bucket policy.
Map<String, dynamic> linkPolicyStatement(String bucket) => {
  'Sid': kLinkPolicySid,
  'Effect': 'Allow',
  'Principal': '*',
  'Action': 's3:GetObject',
  'Resource': 'arn:aws:s3:::$bucket/$kPublicPrefix*',
};

/// [existing] with the links statement added. Other statements stay as they are.
/// Throws [FormatException] when [existing] is not a policy document.
String mergeLinkPolicy(String bucket, String? existing) {
  final doc = existing == null || existing.trim().isEmpty
      ? <String, dynamic>{'Version': '2012-10-17', 'Statement': <Object?>[]}
      : Map<String, dynamic>.from(jsonDecode(existing) as Map);
  final raw = doc['Statement'];
  final statements = <Object?>[if (raw is List) ...raw else ?raw]
    ..removeWhere((s) => s is Map && s['Sid'] == kLinkPolicySid);
  doc['Statement'] = [...statements, linkPolicyStatement(bucket)];
  return const JsonEncoder.withIndent('  ').convert(doc);
}

/// [existing] without the links statement, null when nothing else was in it.
/// Throws [FormatException] when [existing] is not a policy document.
String? removeLinkPolicy(String existing) {
  final doc = Map<String, dynamic>.from(jsonDecode(existing) as Map);
  final raw = doc['Statement'];
  final statements = <Object?>[if (raw is List) ...raw else ?raw]
    ..removeWhere((s) => s is Map && s['Sid'] == kLinkPolicySid);
  if (statements.isEmpty) return null;
  doc['Statement'] = statements;
  return const JsonEncoder.withIndent('  ').convert(doc);
}

/// Finds out at first share what this provider can do, with small objects that
/// are gone afterwards. Touches nothing outside `links/`, `probe/` and
/// `inbox/probe-<random>/`.
class LinkAccessProber {
  LinkAccessProber(
    this.store,
    this.access, {
    int Function()? nowMs,
    Random? random,
    this.policyWaits = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 10),
      Duration(seconds: 20),
    ],
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final ObjectStore store;
  final PublicAccess access;
  final int Function() _nowMs;
  final Random _random;

  /// How long a new policy gets to apply before it counts as pending.
  final List<Duration> policyWaits;

  static final Uint8List _page = Uint8List.fromList(
    utf8.encode('<!doctype html><title>obscura probe</title>'),
  );
  static const _html = 'text/html; charset=utf-8';

  String _suffix() => List.generate(
    8,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  /// Whether a policy is in place, then the ACL, then the question. In that
  /// order, or a test run on a bucket that has its policy would read a public
  /// object through the policy and call it the ACL's doing. A network failure is
  /// thrown as a [StoreException] and decides nothing.
  Future<LinkProbeResult> probe() async {
    final suffix = _suffix();
    final pageKey = 'links/probe-$suffix.html';
    final sourceKey = 'probe/$suffix-source';
    final copyKey = 'links/probe-$suffix-copy';
    try {
      await store.put(sourceKey, _page);
      await store.put(pageKey, _page, contentType: _html);
      final viaPolicy = await _reachable(pageKey);
      if (viaPolicy != null) {
        return await _finish(
          LinkAccessMode.policy,
          viaPolicy,
          pageKey,
          sourceKey,
          copyKey,
        );
      }
      var aclTaken = true;
      try {
        await store.put(pageKey, _page, contentType: _html, publicRead: true);
      } on StoreException catch (e) {
        if (e.retryable) rethrow;
        aclTaken = false;
      }
      if (aclTaken) {
        final base = await _reachable(pageKey);
        if (base != null) {
          return await _finish(
            LinkAccessMode.acl,
            base,
            pageKey,
            sourceKey,
            copyKey,
          );
        }
      }
      return await _askForPolicy();
    } finally {
      await _quietDelete([pageKey, sourceKey, copyKey]);
    }
  }

  /// Writes the policy the person agreed to and checks that it does what it
  /// should. If it does not, the bucket gets back what it had.
  Future<LinkProbeResult> applyPolicy(LinkProbeNeedsPolicy asked) async {
    try {
      await access.putBucketPolicy(asked.policy);
    } on StoreException catch (e) {
      if (e.retryable) rethrow;
      return LinkProbeRefused(
        LinkRefusal.noPublicAccess,
        details: e.code ?? '${e.statusCode}',
      );
    }
    final suffix = _suffix();
    final pageKey = 'links/probe-$suffix.html';
    final sourceKey = 'probe/$suffix-source';
    final copyKey = 'links/probe-$suffix-copy';
    LinkProbeResult? result;
    try {
      await store.put(sourceKey, _page);
      await store.put(pageKey, _page, contentType: _html);
      var base = await _reachable(pageKey);
      for (final wait in policyWaits) {
        if (base != null) break;
        await Future<void>.delayed(wait);
        base = await _reachable(pageKey);
      }
      result = base == null
          ? const LinkProbePending()
          : await _finish(
              LinkAccessMode.policy,
              base,
              pageKey,
              sourceKey,
              copyKey,
            );
      return result;
    } finally {
      await _quietDelete([pageKey, sourceKey, copyKey]);
      if (result is! LinkProbeReady && result is! LinkProbePending) {
        await _restorePolicy(asked.previous);
      }
    }
  }

  /// Takes the links statement off the bucket, and leaves every other one. Any
  /// time later this is right, where what the bucket held before may be stale.
  Future<void> takeBackPolicy() async {
    final current = await access.getBucketPolicy();
    if (current == null) return;
    final left = removeLinkPolicy(current);
    if (left == null) {
      await access.deleteBucketPolicy();
    } else {
      await access.putBucketPolicy(left);
    }
  }

  Future<void> _restorePolicy(String? previous) async {
    try {
      if (previous == null) {
        await access.deleteBucketPolicy();
      } else {
        await access.putBucketPolicy(previous);
      }
    } on StoreException {
      // Nothing better to do; the app's statement covers links/ alone.
    }
  }

  /// The policy this bucket would need, with what it holds now kept, for when a
  /// check finds it missing.
  Future<LinkProbeResult> policyOffer() => _askForPolicy();

  Future<LinkProbeResult> _askForPolicy() async {
    final String? previous;
    try {
      previous = await access.getBucketPolicy();
    } on StoreException catch (e) {
      if (e.retryable) rethrow;
      return LinkProbeRefused(
        LinkRefusal.noPublicAccess,
        details: e.code ?? '${e.statusCode}',
      );
    }
    try {
      return LinkProbeNeedsPolicy(
        policy: mergeLinkPolicy(access.bucketName, previous),
        previous: previous,
      );
    } on Object {
      return const LinkProbeRefused(
        LinkRefusal.noPublicAccess,
        details: 'policy not understood',
      );
    }
  }

  /// The first public address that serves [key] without credentials.
  Future<Uri?> _reachable(String key) async {
    for (final base in access.publicBases) {
      final res = await access.anonymousGet(
        base.replace(path: '${base.path}/$key'),
      );
      if (res.ok && _same(res.bytes, _page)) return base;
    }
    return null;
  }

  /// Public access works. Now the rest of what links rely on: HTML comes back as
  /// a page, a server-side copy lands public too, nobody can list and nobody
  /// can read outside `links/`.
  ///
  /// A provider with several servers may apply a new policy on some before the
  /// others and answer either way for minutes, as Hetzner does. A refusal of
  /// something the policy should open then says the policy is not everywhere
  /// yet, not that pages or copies fail.
  Future<LinkProbeResult> _finish(
    LinkAccessMode mode,
    Uri base,
    String pageKey,
    String sourceKey,
    String copyKey,
  ) async {
    Uri at(String key) => base.replace(path: '${base.path}/$key');
    final viaPolicy = mode == LinkAccessMode.policy;
    final page = await access.anonymousGet(at(pageKey));
    if (!page.ok) {
      return viaPolicy
          ? const LinkProbePending()
          : const LinkProbeRefused(LinkRefusal.noPublicAccess);
    }
    if (!servedAsPage(page.headers)) {
      return const LinkProbeRefused(LinkRefusal.htmlNotInline);
    }
    try {
      await store.copy(
        sourceKey,
        copyKey,
        size: _page.length,
        publicRead: mode == LinkAccessMode.acl,
      );
    } on StoreException catch (e) {
      if (e.retryable) rethrow;
      return LinkProbeRefused(
        LinkRefusal.noCopy,
        details: e.code ?? '${e.statusCode}',
      );
    }
    final copied = await access.anonymousGet(at(copyKey));
    if (!copied.ok && viaPolicy) return const LinkProbePending();
    if (!copied.ok || !_same(copied.bytes, _page)) {
      return const LinkProbeRefused(LinkRefusal.noCopy);
    }
    final listing = await access.anonymousGet(
      base.replace(
        path: base.path.isEmpty ? '/' : '${base.path}/',
        queryParameters: {'list-type': '2', 'prefix': kPublicPrefix},
      ),
    );
    if (listing.ok) return const LinkProbeRefused(LinkRefusal.anonymousList);
    final outside = await access.anonymousGet(at(sourceKey));
    if (outside.ok) return const LinkProbeRefused(LinkRefusal.bucketOpen);
    return LinkProbeReady(
      LinkAccess(
        mode: mode,
        base: '$base',
        probedMs: _nowMs(),
        partCopy: await _partCopy(sourceKey, copyKey),
        postUpload: await _postUpload(base),
      ),
    );
  }

  /// Whether a page can upload with a signed form and no credentials, posting
  /// where a page at [base] would, and only where the form says. Checked with a
  /// signed HEAD, since nothing under `inbox/` can be read without one. Null
  /// when the network decided nothing.
  ///
  /// The same form is then posted with a key outside its prefix, which has to
  /// be refused: every visitor of a link holds the form for days, and on a
  /// provider that takes the signature and skips the conditions it would write
  /// anywhere in the bucket, the link pages under `links/` included.
  Future<bool?> _postUpload(Uri base) async {
    final prefix = 'inbox/probe-${_suffix()}/';
    final key = '$prefix${_suffix()}';
    final stray = 'probe/${_suffix()}-post';
    try {
      final form = access.signPostPolicy(
        keyPrefix: prefix,
        maxBytes: 1024,
        expires: DateTime.fromMillisecondsSinceEpoch(
          _nowMs() + const Duration(minutes: 15).inMilliseconds,
        ),
      );
      final url = linkUploadUrl('$base');
      final res = await access.anonymousPost(url, {
        ...form.fields,
        'key': key,
      }, _page);
      if (res.status == 0) return null;
      if (!res.ok) return false;
      final landed = await store.head(key);
      if (landed == null || landed.size != _page.length) return false;
      final outside = await access.anonymousPost(url, {
        ...form.fields,
        'key': stray,
      }, _page);
      if (outside.status == 0) return null;
      return !outside.ok && await store.head(stray) == null;
    } on StoreException catch (e) {
      return e.retryable ? null : false;
    } finally {
      await _quietDelete([key, stray]);
    }
  }

  /// Whether a copy in parts is taken, which only an original of 5 GiB or more
  /// will ever need. Null when the network decided nothing.
  Future<bool?> _partCopy(String sourceKey, String copyKey) async {
    try {
      await access.probePartCopy(sourceKey, '$copyKey-part', _page.length);
      return true;
    } on StoreException catch (e) {
      return e.retryable ? null : false;
    }
  }

  Future<void> _quietDelete(List<String> keys) async {
    for (final key in keys) {
      try {
        await store.delete(key);
      } on StoreException {
        // A leftover probe object holds nothing and costs nothing to speak of.
      }
    }
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
