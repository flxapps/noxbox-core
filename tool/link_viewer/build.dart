// Puts the viewer page together: dart tool/link_viewer/build.dart
// Writes assets/link_viewer/viewer.html, one file with everything inside, and
// assets/link_viewer/viewer-sw.js, the service worker the page registers as
// ./viewer-sw.js next to itself. Run it after changing anything under
// tool/link_viewer/, and raise kLinkViewerVersion in
// packages/core_links/lib/src/link_format.dart, or a bucket that already has
// this version keeps the old page. The version goes into both files from there,
// so the page can tell its own worker from an older one still running.
import 'dart:io';

void main() {
  final here = File(Platform.script.toFilePath()).parent.path;
  final viewer = assembleViewer(here);

  final out = Directory('$here/../../assets/link_viewer')
    ..createSync(recursive: true);
  final pageFile = File('${out.path}/viewer.html')
    ..writeAsStringSync(viewer.page);
  final workerFile = File('${out.path}/viewer-sw.js')
    ..writeAsStringSync(viewer.worker);
  stdout.writeln(
    '${pageFile.path}: ${viewer.page.length} bytes, version ${viewer.version}',
  );
  stdout.writeln('${workerFile.path}: ${workerFile.lengthSync()} bytes');
}

/// The page and its worker from the sources in [here], this folder. With
/// [worker] false the page keeps its `'{{SW_VERSION}}'` mark, which it reads
/// as no worker beside it: a video plays once decrypted whole.
({String page, String worker, String version}) assembleViewer(
  String here, {
  bool worker = true,
}) {
  String read(String path) => File('$here/$path').readAsStringSync();
  final format = read('../../packages/core_links/lib/src/link_format.dart');
  final match = RegExp(r'const int kLinkViewerVersion = (\d+);')
      .firstMatch(format);
  if (match == null) throw StateError('kLinkViewerVersion not found');
  final version = match.group(1)!;

  const sodium = 'vendor/libsodium-sumo-0.8.4';
  final core = [
    read('$sodium/libsodium-sumo.js'),
    read('$sodium/libsodium-wrappers.js'),
    read('src/core.js'),
  ].join('\n');
  // The tone's worker is made from this one text: detail.js leaves its steps
  // where tone.js picks them up.
  final tone = [read('src/detail.js'), read('src/tone.js')].join('\n');
  for (final bad in ['</script', '<!--']) {
    if (core.contains(bad) || tone.contains(bad)) {
      throw StateError('$bad would end the script block');
    }
  }
  final app = read('src/app.js');
  if (app.contains('</script')) throw StateError('app.js would end its script');
  if (!app.contains("'{{SW_VERSION}}'")) {
    throw StateError('app.js lost its version mark');
  }
  final page = read('src/index.html')
      .replaceFirst('{{LICENSE}}', read('$sodium/LICENSE').trim())
      .replaceFirst('{{CSS}}', read('src/viewer.css'))
      .replaceFirst('{{TONE}}', tone)
      .replaceFirst('{{CORE}}', core)
      .replaceFirst(
        '{{APP}}',
        worker ? app.replaceFirst('{{SW_VERSION}}', version) : app,
      );
  final sw = read('src/sw.js');
  if (!sw.contains("'{{VERSION}}'")) {
    throw StateError('sw.js lost its version mark');
  }
  return (
    page: page,
    worker: sw.replaceFirst('{{VERSION}}', version),
    version: version,
  );
}
