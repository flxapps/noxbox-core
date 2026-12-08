@Timeout(Duration(minutes: 5))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'object_store_contract.dart';

/// Runs the contract against a real Apache with mod_dav when
/// `NOXBOX_WEBDAV=1`.
///
/// macOS ships the server (`/usr/sbin/httpd`, or `NOXBOX_HTTPD_BIN`) and its
/// modules (`/usr/libexec/apache2`, or `NOXBOX_HTTPD_MODULES`). It listens
/// on a free loopback port with Basic auth, a temporary document root and a
/// base directory whose name needs escaping, and is stopped when the suite
/// finishes.
void main() {
  final enabled = Platform.environment['NOXBOX_WEBDAV'] == '1';
  final binary = Platform.environment['NOXBOX_HTTPD_BIN'] ?? '/usr/sbin/httpd';
  final modules =
      Platform.environment['NOXBOX_HTTPD_MODULES'] ?? '/usr/libexec/apache2';

  group('WebDAV on Apache',
      skip: enabled ? false : 'set NOXBOX_WEBDAV=1 to run against Apache',
      () {
    late _Apache server;
    late WebDavObjectStore store;

    setUpAll(() async {
      server = await _Apache.start(binary, modules);
      store = WebDavObjectStore(server.config);
    });

    tearDownAll(() async {
      store.close();
      await server.stop();
    });

    objectStoreContract('Apache mod_dav', () => store);

    test('probe reports what the server evaluates', () async {
      final fresh = WebDavObjectStore(server.config);
      try {
        final r = await fresh.probe();
        stdout.writeln('Apache probe: $r');
        expect(r.ok, isTrue, reason: r.message);
        expect(r.supportsIfNoneMatch, isTrue);
        expect(r.supportsIfMatch, isTrue);
        expect(fresh.learnedConfig.chunking, isFalse);
        expect(fresh.learnedConfig.supportsIfMatch, isTrue);
        expect(await fresh.list(prefix: 'probe/').then((p) => p.objects),
            isEmpty);
      } finally {
        fresh.close();
      }
    });

    test('If-Match right after a write waits out the weak ETag', () async {
      final first = await store.put('weak/a', Uint8List.fromList([1]));
      final second = await store.put('weak/a', Uint8List.fromList([2]),
          ifMatch: first.etag);
      expect(await store.get('weak/a'), [2]);
      await expectLater(
        store.put('weak/a', Uint8List.fromList([3]), ifMatch: first.etag),
        throwsA(isA<PreconditionFailed>()),
      );
      expect(etagsEqual(second.etag, first.etag), isFalse);
      await store.delete('weak/a');
    });

    test('keys are stored under names every provider keeps', () async {
      await store.put('Case/UPPER', Uint8List.fromList([1]));
      await store.put('case/upper', Uint8List.fromList([2]));
      expect(await store.get('Case/UPPER'), [1]);
      expect(await store.get('case/upper'), [2]);
      final client = http.Client();
      try {
        final raw = await client.send(
          http.Request('PROPFIND', server.config.baseUrl)
            ..headers.addAll({
              'depth': '1',
              'authorization': server.basicAuth,
            }),
        );
        final body = await raw.stream.bytesToString();
        expect(body, contains('=43ase'));
      } finally {
        client.close();
      }
      await store.deleteMany(['Case/UPPER', 'case/upper']);
    });

    test('a file put there by hand is not a key', () async {
      final dir = Directory('${server.root.path}/library one/hand');
      await dir.create(recursive: true);
      await File('${dir.path}/Foo.TXT').writeAsBytes([1]);
      await File('${dir.path}/ok').writeAsBytes([2]);
      final keys =
          await store.listAll(prefix: 'hand/').map((o) => o.key).toList();
      expect(keys, ['hand/ok']);
      await dir.delete(recursive: true);
    });

    test('space is null where the server reports no quota', () async {
      expect(await store.space(), isNull);
    });

    test('wrong credentials fail with StoreAuthFailure', () async {
      final bad = WebDavObjectStore(WebDavConfig(
        baseUrl: server.config.baseUrl,
        user: server.config.user,
        password: 'not-the-password',
      ));
      try {
        await expectLater(bad.head('any'), throwsA(isA<StoreAuthFailure>()));
        await expectLater(
            bad.list(prefix: ''), throwsA(isA<StoreAuthFailure>()));
      } finally {
        bad.close();
      }
    });

    test('plain http is refused for anything but this machine', () {
      expect(
        () => WebDavObjectStore(WebDavConfig(
          baseUrl: Uri.parse('http://dav.example.com/x/'),
          user: 'u',
          password: 'p',
        )),
        throwsA(isA<StoreException>()
            .having((e) => e.code, 'code', 'InsecureUrl')),
      );
    });
  });

  test('a server that answers every condition with 412 has neither', () async {
    // It refuses a stale If-Match and a taken name as it should, so a probe
    // that only asked that would pass it, and every create and replace would
    // then fail.
    final stored = <String, List<int>>{};
    final client = MockClient((r) async {
      final path = r.url.path;
      if (r.headers.containsKey('if-none-match') ||
          r.headers.containsKey('if-match')) {
        return http.Response('', 412);
      }
      switch (r.method) {
        case 'OPTIONS':
          return http.Response('', 200, headers: {'allow': 'GET, PUT, COPY'});
        case 'MKCOL':
          return http.Response('', 201);
        case 'PUT':
          stored[path] = r.bodyBytes;
          return http.Response('', 201, headers: {'etag': '"1-a"'});
        case 'GET' || 'HEAD':
          final body = stored[path];
          if (body == null) return http.Response('', 404);
          return http.Response.bytes(r.method == 'GET' ? body : const [], 200,
              headers: {'etag': '"1-a"', 'content-length': '${body.length}'});
        case 'DELETE':
          stored.remove(path);
          return http.Response('', 204);
      }
      return http.Response('', 405);
    });
    final store = WebDavObjectStore(
      WebDavConfig(
          baseUrl: Uri.parse('http://127.0.0.1:8080/dav/'),
          user: 'u',
          password: 'p'),
      client: client,
    );
    final r = await store.probe();
    expect(r.ok, isTrue);
    expect(r.supportsIfNoneMatch, isFalse);
    expect(r.supportsIfMatch, isFalse);
    expect(stored, isEmpty);
    await expectLater(store.put('k', Uint8List(1), ifMatch: '"1-a"'),
        throwsA(isA<UnsupportedCondition>()));
  });
}

class _Apache {
  _Apache._(this.process, this.dir, this.root, this.config);

  final Process process;
  final Directory dir;
  final Directory root;
  final WebDavConfig config;

  String get basicAuth =>
      'Basic ${base64.encode(utf8.encode('${config.user}:${config.password}'))}';

  static Future<_Apache> start(String binary, String modules) async {
    if (!File(binary).existsSync()) {
      throw StateError('httpd not found at $binary');
    }
    final port = await _freePort();
    final dir = await Directory.systemTemp.createTemp('noxbox-webdav-');
    final root = Directory('${dir.path}/root')..createSync();
    const user = 'noxbox-test';
    const password = 'noxbox-test-secret';
    final sha = base64.encode(crypto.sha1.convert(utf8.encode(password)).bytes);
    File('${dir.path}/htpasswd').writeAsStringSync('$user:{SHA}$sha\n');
    final conf = File('${dir.path}/httpd.conf');
    String mod(String name, String file) =>
        'LoadModule ${name}_module "$modules/$file"';
    conf.writeAsStringSync([
      'ServerRoot "${dir.path}"',
      'ServerName 127.0.0.1',
      'Listen 127.0.0.1:$port',
      'PidFile "${dir.path}/httpd.pid"',
      mod('mpm_prefork', 'mod_mpm_prefork.so'),
      mod('unixd', 'mod_unixd.so'),
      mod('authn_core', 'mod_authn_core.so'),
      mod('authn_file', 'mod_authn_file.so'),
      mod('authz_core', 'mod_authz_core.so'),
      mod('authz_user', 'mod_authz_user.so'),
      mod('auth_basic', 'mod_auth_basic.so'),
      mod('dav', 'mod_dav.so'),
      mod('dav_fs', 'mod_dav_fs.so'),
      'ErrorLog "${dir.path}/error.log"',
      'LogLevel warn',
      'DavLockDB "${dir.path}/DavLock"',
      'DocumentRoot "${root.path}"',
      '<Directory "${root.path}">',
      '  Dav On',
      '  AuthType Basic',
      '  AuthName "noxbox"',
      '  AuthUserFile "${dir.path}/htpasswd"',
      '  Require valid-user',
      '</Directory>',
    ].join('\n'));
    // NO_DETACH keeps this pid but puts the server in a session of its own:
    // in the foreground prefork signals its whole process group on shutdown,
    // the test runner included.
    final process = await Process.start(
        binary, ['-f', conf.path, '-D', 'NO_DETACH']);
    process.stdout.drain<void>().ignore();
    process.stderr.drain<void>().ignore();

    final base = Uri.parse('http://127.0.0.1:$port/library%20one/');
    final client = http.Client();
    try {
      final deadline = DateTime.now().add(const Duration(seconds: 20));
      while (true) {
        try {
          final r = await client
              .get(Uri.parse('http://127.0.0.1:$port/'))
              .timeout(const Duration(seconds: 2));
          if (r.statusCode == 401) break;
        } catch (_) {
          // Not up yet.
        }
        if (DateTime.now().isAfter(deadline)) {
          process.kill();
          throw StateError('Apache did not answer within 20 s');
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    } finally {
      client.close();
    }
    return _Apache._(
      process,
      dir,
      root,
      WebDavConfig(baseUrl: base, user: user, password: password),
    );
  }

  Future<void> stop() async {
    process.kill();
    await process.exitCode.timeout(const Duration(seconds: 10), onTimeout: () {
      process.kill(ProcessSignal.sigkill);
      return -1;
    });
    try {
      await dir.delete(recursive: true);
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
