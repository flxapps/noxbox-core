import 'package:core_sync/core_sync.dart';
import 'package:test/test.dart';

RestoreFileFacts file(String id, String? name, {String? kind = 'image'}) =>
    RestoreFileFacts(
      id: id,
      createdHlc: id,
      fileName: name,
      sizeBytes: 10,
      kind: kind,
      pairId: null,
      pairRole: null,
      hidden: false,
      trashed: false,
    );

RestoreCollectionFacts album(String id, String? name, {String? parent}) =>
    RestoreCollectionFacts(
      id: id,
      kind: 'album',
      name: name,
      createdHlc: id,
      parentId: parent,
    );

void main() {
  // Names come out of the bucket, so a device that synced a hostile one must
  // not write outside the folder the user chose.
  test('nothing a bucket can say escapes the target', () {
    const options = RestoreOptions(scope: RestoreScope.library);
    const hostile = [
      '../../../.ssh/authorized_keys',
      r'..\..\evil.jpg',
      '/etc/passwd',
      '..',
      '.',
      '',
      '   ',
      'a/../../b.jpg',
      'nul\u0000byte.jpg',
      'bidi\u202Egpj.exe',
      'trailing.dots...',
      '/',
      '../',
    ];
    final albums = [
      album('a1', '../../up'),
      album('a2', '..'),
      album('a3', r'x\y/z', parent: 'a1'),
      album('a4', '/abs'),
    ];
    final files = [
      for (var i = 0; i < hostile.length; i++) file('f$i', hostile[i]),
      file('long', '${'é' * 400}.jpg'),
    ];
    final plan = planRestore(
      files: files,
      memberships: {
        for (final f in files) f.id: const ['a1', 'a2', 'a3', 'a4'],
      },
      folders: restoreFolderPaths(albums, options),
      options: options,
    );
    expect(plan.items, hasLength(files.length * 4));
    final seen = <String>{};
    for (final item in plan.items) {
      final path = item.relPath;
      expect(path.startsWith('/'), isFalse, reason: path);
      expect(path.contains(r'\'), isFalse, reason: path);
      expect(path.contains('\u0000'), isFalse, reason: path);
      expect(path.contains('\u202E'), isFalse, reason: path);
      for (final segment in path.split('/')) {
        expect(segment, isNot(anyOf('', '.', '..')), reason: path);
        expect(segment.codeUnits.length, lessThanOrEqualTo(255), reason: path);
      }
      expect(seen.add(path.toLowerCase()), isTrue, reason: path);
    }
    final last = plan.items.where((i) => i.fileId == 'f0').first.relPath;
    expect(last, endsWith('/authorized_keys'));
    expect(
      plan.items.where((i) => i.fileId == 'long').first.relPath,
      endsWith('.jpg'),
    );
  });

  test('a clash gets a suffix, ignoring case, the older keeping the name', () {
    const options = RestoreOptions(scope: RestoreScope.library);
    final plan = planRestore(
      files: [file('1', 'IMG.JPG'), file('2', 'img.jpg'), file('3', 'Sub')],
      memberships: {
        for (final id in ['1', '2', '3']) id: const ['a'],
      },
      folders: restoreFolderPaths([
        album('a', 'A'),
        album('s', 'Sub', parent: 'a'),
      ], options),
      options: options,
    );
    expect(plan.items.map((i) => i.relPath), [
      'A/IMG.JPG',
      'A/img (2).jpg',
      'A/Sub (2)',
    ]);
  });
}
