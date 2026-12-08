@Timeout(Duration(minutes: 5))
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import 'object_store_contract.dart';

/// Runs the contract against a real MinIO when `NOXBOX_MINIO=1`.
///
/// The server binary comes from Homebrew (`/opt/homebrew/bin/minio`) or
/// `NOXBOX_MINIO_BIN`; it listens on a free loopback port with a temporary
/// data directory and is killed when the suite finishes.
void main() {
  final enabled = Platform.environment['NOXBOX_MINIO'] == '1';
  final binary = Platform.environment['NOXBOX_MINIO_BIN'] ?? '/opt/homebrew/bin/minio';

  group('MinIO', skip: enabled ? false : 'set NOXBOX_MINIO=1 to run against MinIO', () {
    late _MinioServer server;
    late S3ObjectStore store;

    setUpAll(() async {
      server = await _MinioServer.start(binary);
      store = S3ObjectStore(server.config);
      await store.createBucket();
    });

    tearDownAll(() async {
      store.close();
      await server.stop();
    });

    objectStoreContract('MinIO', () => store);

    test('createBucket is idempotent', () async {
      expect(await store.createBucket(), isFalse);
    });

    test('probe reports list, write and conditional write support', () async {
      final r = await store.probe();
      expect(r.ok, isTrue, reason: r.message);
      expect(r.canList, isTrue);
      expect(r.canWrite, isTrue);
      // Outcome is reported, not asserted: it documents what this MinIO does.
      printOnFailure('probe: $r');
      stdout.writeln('MinIO probe: $r');
      expect(await store.list(prefix: 'probe/').then((p) => p.objects), isEmpty);
    });

    test('wrong credentials fail with StoreAuthFailure', () async {
      final bad = S3ObjectStore(server.config.copyWith(secretKey: 'not-the-secret-key'));
      try {
        await expectLater(bad.head('any'), throwsA(isA<StoreAuthFailure>()));
        await expectLater(bad.list(prefix: ''), throwsA(isA<StoreAuthFailure>()));
      } finally {
        bad.close();
      }
    });

    test('a signed POST form uploads under its prefix, at most its size', () async {
      final prefix = 'inbox/post-${DateTime.now().microsecondsSinceEpoch}/';
      final form = store.signPostPolicy(
        keyPrefix: prefix,
        maxBytes: 64,
        expires: DateTime.now().add(const Duration(minutes: 5)),
      );
      Future<int> post(String key, int bytes) async => (await store.anonymousPost(
            form.url,
            {...form.fields, 'key': key},
            Uint8List(bytes),
          ))
          .status;
      expect(await post('${prefix}a', 64), inInclusiveRange(200, 299));
      expect((await store.head('${prefix}a'))?.size, 64);
      expect(await post('outside/a', 10), inInclusiveRange(400, 499));
      expect(await store.head('outside/a'), isNull);
      expect(await post('${prefix}b', 65), inInclusiveRange(400, 499));
      expect(await store.head('${prefix}b'), isNull);
      await store.delete('${prefix}a');
    });

    test('a missing bucket is a StoreException, never ObjectNotFound', () async {
      final other = S3ObjectStore(server.config.copyWith(bucket: 'no-such-bucket-here'));
      final noBucket = isA<StoreException>()
          .having((e) => e.code, 'code', 'NoSuchBucket')
          .having((e) => e, 'type', isNot(isA<ObjectNotFound>()));
      try {
        await expectLater(other.get('k'), throwsA(noBucket));
        await expectLater(other.list(prefix: ''), throwsA(noBucket));
      } finally {
        other.close();
      }
    });
  });
}

class _MinioServer {
  _MinioServer._(this.process, this.dataDir, this.config);

  final Process process;
  final Directory dataDir;
  final S3Config config;

  static Future<_MinioServer> start(String binary) async {
    if (!File(binary).existsSync()) {
      throw StateError('MinIO binary not found at $binary');
    }
    final port = await _freePort();
    final consolePort = await _freePort();
    final dir = await Directory.systemTemp.createTemp('noxbox-minio-');
    const user = 'noxbox-test';
    const password = 'noxbox-test-secret';
    final process = await Process.start(
      binary,
      [
        'server',
        '--address', '127.0.0.1:$port',
        '--console-address', '127.0.0.1:$consolePort',
        '--quiet',
        dir.path,
      ],
      environment: {
        'MINIO_ROOT_USER': user,
        'MINIO_ROOT_PASSWORD': password,
        'MINIO_BROWSER': 'off',
        'MINIO_UPDATE': 'off',
      },
    );
    // Drain output so the process never blocks on a full pipe.
    process.stdout.drain<void>().ignore();
    process.stderr.drain<void>().ignore();

    final endpoint = Uri.parse('http://127.0.0.1:$port');
    final client = http.Client();
    try {
      final deadline = DateTime.now().add(const Duration(seconds: 30));
      while (true) {
        try {
          final r = await client
              .get(endpoint.replace(path: '/minio/health/live'))
              .timeout(const Duration(seconds: 2));
          if (r.statusCode == 200) break;
        } catch (_) {
          // Not up yet.
        }
        if (DateTime.now().isAfter(deadline)) {
          process.kill();
          throw StateError('MinIO did not become healthy within 30 s');
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    } finally {
      client.close();
    }

    return _MinioServer._(
      process,
      dir,
      S3Config(
        endpoint: endpoint,
        region: 'us-east-1',
        bucket: 'noxbox-test',
        accessKey: user,
        secretKey: password,
      ),
    );
  }

  Future<void> stop() async {
    process.kill();
    await process.exitCode.timeout(const Duration(seconds: 10), onTimeout: () {
      process.kill(ProcessSignal.sigkill);
      return -1;
    });
    try {
      await dataDir.delete(recursive: true);
    } on FileSystemException {
      // Leftovers in the temp dir are harmless.
    }
  }

  static Future<int> _freePort() async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    return port;
  }
}
