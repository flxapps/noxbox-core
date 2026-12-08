@Timeout(Duration(minutes: 20))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import 'object_store_contract.dart';

/// The contract against a real WebDAV server, in a folder of its own.
/// Skipped unless `NOXBOX_LIVE_WEBDAV_URL`, `_USER` and `_PASSWORD` are set.
///
/// Every run works in `run-<random>/` inside the given folder, which has to
/// exist and hold nothing else, and deletes that run folder at the end. The
/// address and the credentials are never printed: the address names a person.
void main() {
  final env = Platform.environment;
  final url = env['NOXBOX_LIVE_WEBDAV_URL'] ?? '';
  final user = env['NOXBOX_LIVE_WEBDAV_USER'] ?? '';
  final password = env['NOXBOX_LIVE_WEBDAV_PASSWORD'] ?? '';
  final enabled = url.isNotEmpty && user.isNotEmpty && password.isNotEmpty;

  group(
    'WebDAV live',
    skip: enabled ? false : 'no live WebDAV configured',
    () {
      late Uri folder;
      late Uri run;
      late WebDavObjectStore store;
      var probeChunking = false;

      setUpAll(() async {
        folder = _withSlash(Uri.parse(url));
        final id = Random.secure().nextInt(1 << 32).toRadixString(16);
        run = folder.replace(path: '${folder.path}run-$id/');
        store = WebDavObjectStore(
          WebDavConfig(baseUrl: run, user: user, password: password),
        );
        final probe = await store.probe(within: folder);
        stdout.writeln(
          'live probe: ok ${probe.ok}, If-None-Match ${probe.supportsIfNoneMatch}, '
          'If-Match ${probe.supportsIfMatch}, '
          'chunking ${store.learnedConfig.chunking}',
        );
        expect(probe.ok, isTrue, reason: 'the probe failed');
        probeChunking = store.learnedConfig.chunking ?? false;
      });

      tearDownAll(() async {
        store.close();
        // Only ever the run folder this suite made, inside the given one.
        expect(run.path.startsWith(folder.path), isTrue);
        expect(run.pathSegments.where((s) => s.isNotEmpty).last,
            startsWith('run-'));
        final auth = base64Encode(utf8.encode('$user:$password'));
        final res = await http.Client().send(
          http.Request('DELETE', run)..headers['authorization'] = 'Basic $auth',
        );
        stdout.writeln('run folder removed: ${res.statusCode}');
      });

      objectStoreContract('live WebDAV', () => store);

      test('a streamed upload stopped mid-body, then sent again in full',
          () async {
        // Without chunked uploads a large original goes up in one streamed
        // PUT, and a stopped one starts again from zero. What the server keeps
        // of the stopped one decides whether a reader can meet a torn object.
        const length = 12 * 1024 * 1024;
        final rnd = Random(11);
        final bytes = Uint8List.fromList(
          List.generate(length, (_) => rnd.nextInt(256)),
        );
        Stream<List<int>> from(int start) async* {
          for (var at = start; at < length; at += 64 * 1024) {
            yield Uint8List.sublistView(bytes, at, min(at + 64 * 1024, length));
          }
        }

        const key = 'stream-stopped';
        final abort = AbortSignal();
        var sent = 0;
        Object? error;
        try {
          await store.putStream(key, length, from, abort: abort, onSent: (n) {
            sent += n;
            if (sent >= 3 * 1024 * 1024) abort.abort();
          });
        } on Object catch (e) {
          error = e;
        }
        expect(error, isA<WriteAborted>());
        // Some servers finish writing a dropped body a moment later.
        await Future<void>.delayed(const Duration(seconds: 3));
        final left = await store.head(key);
        stdout.writeln(
          'a streamed upload stopped after ${sent >> 20} MiB leaves: '
          '${left == null ? 'nothing' : '${left.size} of $length bytes'}',
        );

        final info = await store.putStream(key, length, from);
        expect(info.size, length);
        final back = await store.get(key);
        expect(back.length, length);
        expect(back, bytes);
        stdout.writeln('sent again in full: $length bytes read back');

        Object? second;
        try {
          await store.putStream(key, length, from, ifNoneMatch: true);
        } on StoreException catch (e) {
          second = e;
        }
        stdout.writeln(
          'a conditional streamed upload over it: '
          '${second == null ? 'went through' : second.runtimeType}',
        );
        expect(
          second,
          anyOf(isA<PreconditionFailed>(), isA<UnsupportedCondition>()),
        );
        expect(capabilitiesOf(store).multipartUpload, probeChunking);
      });

      test('space is reported or says it is not', () async {
        final space = await spaceOf(store);
        stdout.writeln(
          'space: ${space == null ? 'not reported' : 'used ${space.usedBytes}, free ${space.freeBytes}'}',
        );
      });
    },
  );
}

Uri _withSlash(Uri u) =>
    u.path.endsWith('/') ? u : u.replace(path: '${u.path}/');
