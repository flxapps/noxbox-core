import 'dart:convert';

import 'package:core_crypto/core_crypto.dart' show CryptoFailure;
import 'package:core_storage/core_storage.dart';

import 'link_access.dart';
import 'link_crypto.dart';
import 'link_format.dart';

/// Why people cannot open a link, or a bucket cannot serve one.
enum LinkProblem {
  /// Nothing can be read without credentials.
  noPublicAccess,

  /// Web pages come back as downloads.
  htmlNotInline,

  /// The provider will not copy inside the bucket.
  noCopy,

  /// Anyone can list the bucket.
  anonymousList,

  /// Anyone can read outside `links/`.
  bucketOpen,

  /// A new policy has not taken effect yet.
  policyPending,

  /// Refused without credentials, while the object is there.
  pageRefused,
  lockRefused,
  manifestRefused,
  previewRefused,

  /// The object is not in the bucket.
  pageMissing,
  lockMissing,
  manifestMissing,

  /// The manifest does not open with this device's key.
  manifestSealed,

  /// No answer at all, which says nothing about the bucket.
  noAnswer,
}

LinkProblem problemOfRefusal(LinkRefusal refusal) => switch (refusal) {
  LinkRefusal.noPublicAccess => LinkProblem.noPublicAccess,
  LinkRefusal.htmlNotInline => LinkProblem.htmlNotInline,
  LinkRefusal.noCopy => LinkProblem.noCopy,
  LinkRefusal.anonymousList => LinkProblem.anonymousList,
  LinkRefusal.bucketOpen => LinkProblem.bucketOpen,
};

/// What last went wrong with public access to a bucket. Stays until a test or a
/// check finds it working.
class LinkTrouble {
  const LinkTrouble(this.problem, this.ms, {this.code});

  /// Null on a value this build cannot read.
  static LinkTrouble? parse(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final j = jsonDecode(value);
      if (j is! Map) return null;
      final name = j['problem'];
      final problem = LinkProblem.values.where((p) => p.name == name);
      if (problem.isEmpty) return null;
      return LinkTrouble(
        problem.first,
        (j['ms'] as num?)?.toInt() ?? 0,
        code: j['code'] as String?,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  final LinkProblem problem;
  final int ms;

  /// The provider's own code or status when it gave one.
  final String? code;

  String encode() =>
      jsonEncode({'v': 1, 'problem': problem.name, 'ms': ms, 'code': ?code});
}

/// What a check of one link found, in the order a browser needs it.
class LinkCheckResult {
  const LinkCheckResult({
    required this.pageOk,
    this.pageFresh,
    this.lockOk,
    this.manifestOk,
    this.previewOk,
    this.items,
    this.problem,
    this.code,
  });

  final bool pageOk;

  /// Whether the page came back telling a browser to ask again each time, as
  /// it was written. A provider that drops the header leaves browsers to keep
  /// an old page for a while; links still open. Null when no page came back.
  final bool? pageFresh;

  /// Null when the link has none, or the check did not get that far.
  final bool? lockOk;
  final bool? manifestOk;
  final bool? previewOk;

  /// How many files the manifest holds, once it opened.
  final int? items;
  final LinkProblem? problem;
  final String? code;

  bool get ok => problem == null;

  /// A problem with what the world may read, which every link here would share.
  bool get isAccessProblem => switch (problem) {
    LinkProblem.pageRefused ||
    LinkProblem.lockRefused ||
    LinkProblem.manifestRefused ||
    LinkProblem.previewRefused ||
    LinkProblem.htmlNotInline => true,
    _ => false,
  };
}

/// Asks for a link what a browser would, without credentials. Writes nothing.
class LinkChecker {
  LinkChecker(this.store, this.access, this.crypto);

  final ObjectStore store;
  final PublicAccess access;
  final LinkCrypto crypto;

  /// Whether a refused object is there at all. Without credentials a bucket
  /// answers 403 for what does not exist as well as for what may not be read.
  Future<LinkProblem> _refusedOrMissing(
    String key,
    LinkProblem refused,
    LinkProblem missing,
  ) async => await store.head(key) == null ? missing : refused;

  Future<LinkCheckResult> check(LinkConfig config, LinkAccess known) async {
    Uri at(String key) => Uri.parse('${known.base}/$key');

    final pageKey = linkPageKeyOf(config.viewer);
    final page = await access.anonymousGet(at(pageKey));
    if (page.status == 0) {
      return const LinkCheckResult(
        pageOk: false,
        problem: LinkProblem.noAnswer,
      );
    }
    if (!page.ok) {
      return LinkCheckResult(
        pageOk: false,
        code: '${page.status}',
        problem: await _refusedOrMissing(
          pageKey,
          LinkProblem.pageRefused,
          LinkProblem.pageMissing,
        ),
      );
    }
    if (!servedAsPage(page.headers)) {
      return const LinkCheckResult(
        pageOk: false,
        problem: LinkProblem.htmlNotInline,
      );
    }
    final fresh = (page.headers['cache-control'] ?? '').toLowerCase().contains(
      kLinkPageCacheControl,
    );

    bool? lockOk;
    if (config.hasPassword) {
      final key = linkLockKey(config.id);
      final lock = await access.anonymousGet(at(key));
      if (lock.status == 0) {
        return LinkCheckResult(
          pageOk: true,
          pageFresh: fresh,
          problem: LinkProblem.noAnswer,
        );
      }
      if (!lock.ok) {
        return LinkCheckResult(
          pageOk: true,
          pageFresh: fresh,
          lockOk: false,
          code: '${lock.status}',
          problem: await _refusedOrMissing(
            key,
            LinkProblem.lockRefused,
            LinkProblem.lockMissing,
          ),
        );
      }
      lockOk = true;
    }

    final key = linkManifestKey(config.id);
    final sealed = await access.anonymousGet(at(key));
    if (sealed.status == 0) {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        problem: LinkProblem.noAnswer,
      );
    }
    if (!sealed.ok) {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: false,
        code: '${sealed.status}',
        problem: await _refusedOrMissing(
          key,
          LinkProblem.manifestRefused,
          LinkProblem.manifestMissing,
        ),
      );
    }
    final LinkManifest manifest;
    try {
      manifest = LinkManifest.fromJson(
        Map<String, dynamic>.from(
          jsonDecode(
            crypto.openManifest(sealed.bytes, config.linkKey, config.id),
          ) as Map,
        ),
      );
    } on UnsupportedManifest {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: true,
      );
    } on CryptoFailure {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: false,
        problem: LinkProblem.manifestSealed,
      );
    } on FormatException {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: false,
        problem: LinkProblem.manifestSealed,
      );
    } on TypeError {
      // JSON that is no object.
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: false,
        problem: LinkProblem.manifestSealed,
      );
    }

    final items = manifest.items.length;
    final sample = manifest.items
        .map((i) => i.thumbS ?? i.thumbL)
        .whereType<String>()
        .firstOrNull;
    if (sample == null) {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: true,
        items: items,
      );
    }
    final preview = await access.anonymousGet(
      at('${linkPrefixOf(config.id)}$sample'),
    );
    if (preview.status == 0) {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: true,
        items: items,
        problem: LinkProblem.noAnswer,
      );
    }
    if (!preview.ok) {
      return LinkCheckResult(
        pageOk: true,
        pageFresh: fresh,
        lockOk: lockOk,
        manifestOk: true,
        previewOk: false,
        items: items,
        code: '${preview.status}',
        problem: LinkProblem.previewRefused,
      );
    }
    return LinkCheckResult(
      pageOk: true,
      pageFresh: fresh,
      lockOk: lockOk,
      manifestOk: true,
      previewOk: true,
      items: items,
    );
  }
}
