import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

const _hlc = '01700000000000-0000-aaaaaaaa-0000-4000-8000-000000000001';

void main() {
  test('the slices and the years both add up to the usage total, and a file '
      'lands in the year of its own wall clock', () async {
    final db = LibraryDb.memory();
    addTearDown(db.close);

    Future<void> add(
      String id, {
      String? kind = 'image',
      int bytes = 100,
      int? captureMs,
      int? tz,
      bool trashed = false,
      bool archived = false,
      bool hidden = false,
      String? pairRole,
      String created = _hlc,
      String? deleted,
      String? meta = '{}',
    }) => db
        .into(db.files)
        .insert(
          FilesCompanion.insert(
            id: id,
            createdHlc: Value(created),
            metaJson: Value(meta),
            kind: Value(kind),
            originalBytes: Value(bytes),
            thumbSBytes: const Value(1),
            thumbLBytes: const Value(2),
            captureMs: Value(captureMs),
            tzOffsetMin: Value(tz),
            trashedMs: Value(trashed ? 1 : null),
            archived: Value(archived),
            hidden: Value(hidden),
            pairRole: Value(pairRole),
            deletedHlc: Value(deleted),
          ),
        );

    final newYearsEve = DateTime.utc(
      2019,
      12,
      31,
      23,
      30,
    ).millisecondsSinceEpoch;
    final july = DateTime(2015, 7, 1).millisecondsSinceEpoch;
    // 23:30 UTC is already next year an hour east, still this year an hour west.
    await add('east', bytes: 10, captureMs: newYearsEve, tz: 60);
    await add('west', bytes: 20, captureMs: newYearsEve, tz: -60);
    // No zone of its own: the device's.
    await add('video', kind: 'video', bytes: 1000, captureMs: july);
    // A companion adds bytes, no count.
    await add(
      'clip',
      kind: 'video',
      bytes: 50,
      captureMs: july,
      pairRole: 'motion',
    );
    await add(
      'trashed',
      kind: 'video',
      bytes: 5000,
      captureMs: july,
      trashed: true,
    );
    await add('archived', bytes: 3000, captureMs: july, archived: true);
    await add('hidden', bytes: 4000, captureMs: july, hidden: true);
    await add('sealed', kind: null, bytes: 7, meta: null);
    // Neither has reached the bucket as a live file.
    await add('pending', bytes: 900000, created: '');
    await add('gone', bytes: 900000, deleted: _hlc);

    final stats = await db.storageStats();
    final usage = await db.storageUsage();

    expect(stats.all.totalBytes, usage.totalBytes);
    expect(stats.all.count, usage.fileCount);
    expect(stats.photoCount, usage.imageCount);
    expect(stats.videoCount, usage.videoCount);
    expect(stats.trash.totalBytes, 5003);
    expect(stats.trash.count, usage.trashedCount);
    expect(
      stats.photos.originalBytes +
          stats.videos.originalBytes +
          stats.otherKinds.originalBytes +
          stats.thumbBytes +
          stats.trash.totalBytes,
      usage.totalBytes,
    );
    expect(
      stats.years.fold<int>(0, (a, y) => a + y.totalBytes) +
          stats.undated.totalBytes,
      usage.totalBytes,
    );

    final years = {for (final y in stats.years) y.year: y};
    expect(years.keys, unorderedEquals([2015, 2019, 2020]));
    expect(years[2019]!.photos.originalBytes, 20);
    expect(years[2020]!.photos.originalBytes, 10);
    expect(years[2015]!.videos.originalBytes, 6050);
    expect(years[2015]!.videos.count, 2);
    expect(stats.undated.originalBytes, 7);

    // Only what the viewer can open from a grid.
    expect(stats.largest.map((f) => f.id), ['video', 'west', 'east']);
    expect(stats.oldest?.captureMs, july);
    expect(stats.newest?.captureMs, newYearsEve);
  });
}
