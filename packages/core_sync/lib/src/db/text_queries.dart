import 'dart:math' as math;

import 'package:drift/drift.dart';

import 'face_queries.dart';
import 'library_db.dart';

/// The full-text index over `ml_text.body`. Trigrams, so a term matches inside a
/// word as `LIKE` does elsewhere in search, which is what finds `rechnung` in
/// `Stromrechnung`. A term under three characters cannot match here, see
/// [textFilesMatching] for those. An empty body has no row in the index.
const List<String> createTextIndexSql = [
  "CREATE VIRTUAL TABLE IF NOT EXISTS ml_text_fts USING fts5(body, content='ml_text', "
      "content_rowid='rowid', tokenize='trigram remove_diacritics 1')",
  'CREATE TRIGGER IF NOT EXISTS ml_text_fts_insert AFTER INSERT ON ml_text '
      "WHEN new.body IS NOT NULL AND new.body != '' BEGIN "
      'INSERT INTO ml_text_fts(rowid, body) VALUES (new.rowid, new.body); END',
  'CREATE TRIGGER IF NOT EXISTS ml_text_fts_delete AFTER DELETE ON ml_text '
      "WHEN old.body IS NOT NULL AND old.body != '' BEGIN "
      'INSERT INTO ml_text_fts(ml_text_fts, rowid, body) '
      "VALUES ('delete', old.rowid, old.body); END",
];

/// Shortest term the index can answer.
const int kTextIndexMinTerm = 3;

/// Shortest term that reaches the text at all. One character as a word is a
/// bullet, an article or a digit on every receipt, and the name and caption
/// already match it in nearly every file.
const int kTextMinTerm = 2;

/// [term] as one literal phrase of FTS5's query language, or null when it is too
/// short to match.
String? textMatchOf(String term) => term.runes.length < kTextIndexMinTerm
    ? null
    : '"${term.replaceAll('"', '""')}"';

/// The rows of `ml_text` matching one bound [textMatchOf].
const String kTextMatchFilesSql =
    'SELECT t.file_id FROM ml_text t WHERE t.rowid IN '
    '(SELECT rowid FROM ml_text_fts WHERE ml_text_fts MATCH ?)';

/// The rows of `ml_text` holding a two-character term as a word of its own. The
/// index finds the bodies where it follows a gap or opens the text, a `GLOB` on
/// those checks that it ends in a gap too, and a body that is nothing but the term
/// has no trigram, so it is compared whole. The two edges may come from two
/// occurrences, which only matters for a body that holds both halves of a miss.
const String kShortTextFilesSql =
    'SELECT t.file_id FROM ml_text t WHERE t.rowid IN '
    '(SELECT rowid FROM ml_text_fts WHERE ml_text_fts MATCH ?) '
    "AND (lower(t.body) || ' ') GLOB ? "
    'UNION SELECT t.file_id FROM ml_text t WHERE t.body IN (?, ?, ?, ?)';

/// What stands between words in read text: whitespace and punctuation. A short
/// term matches with one of these, or the start or end of the text, on each side,
/// so `A4` is found in `DIN-A4,` and not in `SA45`, and `er` not in `über`.
const String _wordGaps =
    ' \n\r\t.,;:!?()[]{}"\'/\\+*=<>|&#%@_~€\$£§°„“”‘’«»–—·•-';

/// [_wordGaps] as one `GLOB` class: `]` has to come first and `-` last.
final String _gapClass = '[]${_wordGaps.replaceAll(']', '')}]';

/// The values [kShortTextFilesSql] binds for [term], or null unless it has
/// [kTextMinTerm] characters and fewer than the index needs. Inside words two
/// characters would match nearly every text, so they match only as a word. Case
/// does not count; diacritics do, unlike in the index: `Ä4` does not find `A4`.
List<String>? shortTextValuesOf(String term) {
  final runes = term.runes.toList();
  if (runes.length < kTextMinTerm || runes.length >= kTextIndexMinTerm) {
    return null;
  }
  final chars = [for (final r in runes) String.fromCharCode(r)];
  String phrase(String text) => '"${text.replaceAll('"', '""')}"';
  final match = [
    for (final gap in _wordGaps.split('')) phrase('$gap$term'),
    for (final gap in _wordGaps.split('')) '^${phrase('$term$gap')}',
  ].join(' OR ');
  // SQLite's lower() folds ASCII only, so other letters keep both cases. A
  // literal right after the star lets GLOB skip ahead to it.
  final glob = StringBuffer('*');
  for (final ch in chars) {
    final lower = ch.toLowerCase();
    final upper = ch.toUpperCase();
    if (ch == '*' || ch == '?' || ch == '[') {
      glob.write('[$ch]');
    } else if (ch.codeUnitAt(0) < 0x80 || lower == upper) {
      glob.write(lower);
    } else if (lower.length == 1 && upper.length == 1) {
      glob.write('[$lower$upper]');
    } else {
      glob.write(ch);
    }
  }
  glob.write('$_gapClass*');
  Set<String> cases(String ch) => {
    ch,
    for (final c in [ch.toLowerCase(), ch.toUpperCase()])
      if (c.runes.length == 1) c,
  };
  final bodies = [
    for (final a in cases(chars[0]))
      for (final b in cases(chars[1])) '$a$b',
  ].take(4).toList();
  while (bodies.length < 4) {
    bodies.add(bodies.first);
  }
  return [match, glob.toString(), ...bodies];
}

/// The rows of `ml_text` that hold [term], as SQL selecting `file_id` and the
/// values it binds, or null when no text can answer it. Three characters or more
/// go through the index and match inside words. Two match a whole word. One
/// matches nothing.
({String sql, List<String> values})? textFilesMatching(String term) {
  if (textMatchOf(term) case final phrase?) {
    return (sql: kTextMatchFilesSql, values: [phrase]);
  }
  if (shortTextValuesOf(term) case final values?) {
    return (sql: kShortTextFilesSql, values: values);
  }
  return null;
}

/// How far the text scan has come.
class TextScanCounts {
  const TextScanCounts(this.read, this.total, this.withText);

  final int read;
  final int total;
  final int withText;
}

/// What goes into or comes out of a shard for one file.
typedef FileText = ({String fileId, String body});

extension TextQueries on LibraryDb {
  /// Up to [limit] files without a text row for [version], newest first. [skip]
  /// holds files that failed for a passing reason in this session.
  Future<List<String>> filesToRead(
    int version, {
    int limit = 50,
    Set<String> skip = const {},
  }) async {
    final rows = await customSelect(
      '''
      SELECT f.id AS id FROM files f
      WHERE $kScannableFilesSql
        AND NOT EXISTS (
          SELECT 1 FROM ml_text t WHERE t.file_id = f.id AND t.version = ?
        )
      ORDER BY f.capture_ms DESC
      LIMIT ?
      ''',
      variables: [
        Variable.withInt(version),
        Variable.withInt(limit + skip.length),
      ],
    ).get();
    return [
      for (final r in rows)
        if (!skip.contains(r.read<String>('id'))) r.read<String>('id'),
    ].take(limit).toList();
  }

  /// Whether [fileId] is a file the scan reads and has no text row yet.
  Future<bool> wantsTextRead(String fileId, int version) async {
    final rows = await customSelect(
      '''
      SELECT 1 FROM files f
      WHERE f.id = ? AND $kScannableFilesSql
        AND NOT EXISTS (
          SELECT 1 FROM ml_text t WHERE t.file_id = f.id AND t.version = ?
        )
      ''',
      variables: [Variable.withString(fileId), Variable.withInt(version)],
    ).get();
    return rows.isNotEmpty;
  }

  /// One pass over `files`; the primary key of `ml_text` holds the join to one
  /// row per file. `nullif` leaves out a body that is empty as well as none.
  Future<TextScanCounts> textScanCounts(int version) async {
    final row = await customSelect(
      '''
      SELECT count(*) AS total, count(t.file_id) AS done,
        count(nullif(t.body, '')) AS with_text
      FROM files f
      LEFT JOIN ml_text t ON t.file_id = f.id AND t.version = ?
      WHERE $kScannableFilesSql
      ''',
      variables: [Variable.withInt(version)],
    ).getSingle();
    return TextScanCounts(
      row.read<int>('done'),
      row.read<int>('total'),
      row.read<int>('with_text'),
    );
  }

  /// The first row for a file stays. Null [body] stays out of every shard, since
  /// another device may well read that thumbnail.
  Future<void> storeFileText({
    required String fileId,
    required int version,
    required String? body,
  }) => into(mlTexts).insert(
    MlTextsCompanion.insert(
      fileId: fileId,
      version: version,
      body: Value(body),
      shipped: Value(body == null),
    ),
    mode: InsertMode.insertOrIgnore,
  );

  /// What a shard of another device says, under the same rule.
  Future<void> storeShardTexts(List<FileText> files, int version) => batch((b) {
    b.insertAll(mlTexts, [
      for (final f in files)
        MlTextsCompanion.insert(
          fileId: f.fileId,
          version: version,
          body: Value(f.body),
          shipped: const Value(true),
        ),
    ], mode: InsertMode.insertOrIgnore);
  });

  /// Rows not yet in a shard.
  Future<List<FileText>> unshippedTexts(int version, {int limit = 1000}) async {
    final rows =
        await (select(mlTexts)
              ..where(
                (t) =>
                    t.version.equals(version) &
                    t.shipped.equals(false) &
                    t.body.isNotNull(),
              )
              ..limit(limit))
            .get();
    return [for (final r in rows) (fileId: r.fileId, body: r.body!)];
  }

  Future<void> markTextsShipped(List<String> fileIds, int version) =>
      transaction(() async {
        for (var i = 0; i < fileIds.length; i += 500) {
          final end = math.min(i + 500, fileIds.length);
          await (update(mlTexts)..where(
                (t) =>
                    t.version.equals(version) &
                    t.fileId.isIn(fileIds.sublist(i, end)),
              ))
              .write(const MlTextsCompanion(shipped: Value(true)));
        }
      });

  /// What was read in a file, null when nothing was.
  Future<String?> textOfFile(String fileId) async {
    final rows = await (select(
      mlTexts,
    )..where((t) => t.fileId.equals(fileId) & t.body.isNotNull())).get();
    for (final r in rows) {
      if (r.body!.isNotEmpty) return r.body;
    }
    return null;
  }

  /// Removes what is stored for files that are gone for good.
  Future<void> dropTextOfDeletedFiles() => customStatement(
    'DELETE FROM ml_text WHERE file_id IN '
    '(SELECT id FROM files WHERE deleted_hlc IS NOT NULL)',
  );
}
