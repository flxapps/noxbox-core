import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

S3Config _config({bool pathStyle = true, String host = '127.0.0.1:9000'}) =>
    S3Config(
      endpoint: Uri.parse('http://$host'),
      region: 'us-east-1',
      bucket: 'bkt',
      accessKey: 'AKIAEXAMPLE',
      secretKey: 'hunter2-secret-value',
      pathStyle: pathStyle,
    );

String _xmlError(String code, String message) =>
    '<?xml version="1.0" encoding="UTF-8"?><Error><Code>$code</Code>'
    '<Message>$message</Message><RequestId>x</RequestId></Error>';

void main() {
  group('S3Config', () {
    test('json round trip and defaults', () {
      final c = S3Config(
        endpoint: Uri.parse('https://s3.eu-central-1.amazonaws.com'),
        region: 'eu-central-1',
        bucket: 'b',
        accessKey: 'AKIAEXAMPLE',
        secretKey: 's3cr3t',
      );
      expect(c.pathStyle, isFalse);
      expect(_config().pathStyle, isTrue);
      final back = S3Config.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
      expect(back, c);
      expect(back.copyWith(bucket: 'x').bucket, 'x');
    });

    test('toString hides the secret and most of the access key', () {
      final s = _config().toString();
      expect(s, isNot(contains('hunter2')));
      expect(s, isNot(contains('AKIAEXAMPLE')));
      expect(s, contains('AKIA'));
      expect(s, contains('<redacted>'));
    });
  });

  group('S3ObjectStore addressing', () {
    test('path style puts the bucket in the path and encodes the key', () async {
      late http.Request seen;
      final client = MockClient((r) async {
        seen = r;
        return http.Response('', 200, headers: {'etag': '"abc"'});
      });
      final store = S3ObjectStore(_config(), client: client);
      await store.put('a b/c+d/✓.bin', Uint8List.fromList([1, 2]));
      expect(seen.url.toString(), 'http://127.0.0.1:9000/bkt/a%20b/c%2Bd/%E2%9C%93.bin');
      expect(seen.headers['host'], '127.0.0.1:9000');
      expect(seen.headers['x-amz-content-sha256'], SigV4.hexSha256([1, 2]));
      expect(seen.headers['authorization'], startsWith('AWS4-HMAC-SHA256 Credential=AKIAEXAMPLE/'));
      expect(seen.headers['authorization'],
          contains('SignedHeaders=content-type;host;x-amz-content-sha256;x-amz-date,'));
    });

    test('virtual host style prefixes the bucket to the host', () async {
      late http.Request seen;
      final client = MockClient((r) async {
        seen = r;
        return http.Response('', 200, headers: {'content-length': '0'});
      });
      final store = S3ObjectStore(
        _config(pathStyle: false, host: 's3.amazonaws.com'),
        client: client,
      );
      await store.head('k');
      expect(seen.url.toString(), 'http://bkt.s3.amazonaws.com/k');
      expect(seen.headers['host'], 'bkt.s3.amazonaws.com');
    });

    test('sub-resource queries drop the empty value on the wire', () async {
      late http.Request seen;
      final client = MockClient((r) async {
        seen = r;
        return http.Response(
            '<InitiateMultipartUploadResult><UploadId>u1</UploadId></InitiateMultipartUploadResult>', 200);
      });
      final store = S3ObjectStore(_config(), client: client);
      expect(await store.createMultipartUpload('k'), 'u1');
      expect(seen.url.toString(), 'http://127.0.0.1:9000/bkt/k?uploads');
    });
  });

  group('S3ObjectStore errors', () {
    S3ObjectStore storeWith(http.Response Function(http.Request) handler) =>
        S3ObjectStore(_config(), client: MockClient((r) async => handler(r)), maxAttempts: 1);

    test('403 and 401 become StoreAuthFailure', () async {
      final s = storeWith((_) => http.Response(_xmlError('SignatureDoesNotMatch', 'nope'), 403));
      expect(
        () => s.get('k'),
        throwsA(isA<StoreAuthFailure>()
            .having((e) => e.code, 'code', 'SignatureDoesNotMatch')
            .having((e) => e.statusCode, 'status', 403)),
      );
      final s2 = storeWith((_) => http.Response('', 401));
      expect(() => s2.list(prefix: ''), throwsA(isA<StoreAuthFailure>()));
    });

    test('404 on a key is ObjectNotFound, on the bucket a StoreException', () async {
      final s = storeWith((_) => http.Response(_xmlError('NoSuchKey', 'gone'), 404));
      expect(() => s.get('k'), throwsA(isA<ObjectNotFound>()));
      expect(await s.head('k'), isNull);
      final b = storeWith((_) => http.Response(_xmlError('NoSuchBucket', 'gone'), 404));
      expect(
        () => b.list(prefix: ''),
        throwsA(isA<StoreException>()
            .having((e) => e.code, 'code', 'NoSuchBucket')
            .having((e) => e, 'type', isNot(isA<ObjectNotFound>()))),
      );
    });

    test('412 is PreconditionFailed, so is 404 on an If-Match write, and 501 on a conditional put UnsupportedCondition', () async {
      final s = storeWith((_) => http.Response(_xmlError('PreconditionFailed', 'x'), 412));
      expect(() => s.put('k', Uint8List(1), ifNoneMatch: true), throwsA(isA<PreconditionFailed>()));
      // MinIO's answer to an If-Match write on an absent key. The same body
      // on any other PUT stays a missing object.
      final absent = storeWith((_) => http.Response(
          _xmlError('NoSuchKey', 'The specified key does not exist.'), 404));
      expect(() => absent.put('k', Uint8List(1), ifMatch: '"abc"'),
          throwsA(isA<PreconditionFailed>()));
      expect(() => absent.put('k', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<ObjectNotFound>()));
      expect(() => absent.put('k', Uint8List(1)), throwsA(isA<ObjectNotFound>()));
      final n = storeWith((_) => http.Response(_xmlError('NotImplemented', 'x'), 501));
      expect(() => n.put('k', Uint8List(1), ifNoneMatch: true), throwsA(isA<UnsupportedCondition>()));
      expect(() => n.put('k', Uint8List(1)), throwsA(isA<StoreException>()
          .having((e) => e, 'type', isNot(isA<UnsupportedCondition>()))));
    });

    test('a 4xx that rejects the condition header is UnsupportedCondition',
        () async {
      // Backblaze B2 answers a conditional PUT like this.
      final b2 = storeWith((_) =>
          http.Response(_xmlError('InvalidArgument', 'Unsupported header'), 400));
      await expectLater(
        b2.put('k', Uint8List(1), ifNoneMatch: true),
        throwsA(isA<UnsupportedCondition>()
            .having((e) => e.statusCode, 'status', 400)
            .having((e) => e.code, 'code', 'InvalidArgument')),
      );
      await expectLater(
        b2.put('k', Uint8List(1), ifMatch: '"abc"'),
        throwsA(isA<UnsupportedCondition>()),
      );
      // The same answer to an unconditional PUT is an ordinary error.
      await expectLater(
        b2.put('k', Uint8List(1)),
        throwsA(isA<StoreException>()
            .having((e) => e, 'type', isNot(isA<UnsupportedCondition>()))),
      );
      // A codeless 400 counts only when the message names the header.
      final noCode = storeWith((_) => http.Response(
          '<Error><Message>If-None-Match header not supported</Message></Error>',
          400));
      await expectLater(noCode.put('k', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<UnsupportedCondition>()));
      final unrelated = storeWith(
          (_) => http.Response('<Error><Message>bad body</Message></Error>', 400));
      await expectLater(
        unrelated.put('k', Uint8List(1), ifNoneMatch: true),
        throwsA(isA<StoreException>()
            .having((e) => e, 'type', isNot(isA<UnsupportedCondition>()))),
      );
      // 403 and 412 keep their meaning on a conditional PUT.
      final denied = storeWith(
          (_) => http.Response(_xmlError('AccessDenied', 'no'), 403));
      await expectLater(denied.put('k', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<StoreAuthFailure>()));
      final stale = storeWith(
          (_) => http.Response(_xmlError('PreconditionFailed', 'x'), 412));
      await expectLater(stale.put('k', Uint8List(1), ifMatch: '"abc"'),
          throwsA(isA<PreconditionFailed>()));
    });

    test('If-Match is sent as a header and the ETag comes back on put and get',
        () async {
      final seen = <http.Request>[];
      final client = MockClient((r) async {
        seen.add(r);
        return http.Response('body!', 200,
            headers: {'etag': '"e2"', 'content-length': '5'});
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 1);
      final info = await store.put('k', Uint8List(1), ifMatch: '"e1"');
      expect(seen.single.headers['if-match'], '"e1"');
      expect(seen.single.headers.containsKey('if-none-match'), isFalse);
      expect(info.etag, '"e2"');
      final fetched = await store.getWithInfo('k');
      expect(utf8.decode(fetched.bytes), 'body!');
      expect(fetched.etag, '"e2"');
      expect(fetched.info.size, 5);
    });

    test('a provider that compares If-Match with the quotes gets the bare ETag',
        () async {
      // Ceph's gateway, as Hetzner runs it: the stored ETag is unquoted and
      // the header is compared byte for byte, so only the bare value matches.
      var stored = 'e1';
      final sent = <String?>[];
      final client = MockClient((r) async {
        if (r.method == 'HEAD') {
          return http.Response('', 200,
              headers: {'etag': '"$stored"', 'content-length': '1'});
        }
        final header = r.headers['if-match'];
        sent.add(header);
        if (header != null && header != stored) {
          return http.Response(
              '<Error><Code>PreconditionFailed</Code></Error>', 412);
        }
        stored = stored == 'e1' ? 'e2' : 'e3';
        return http.Response('', 200, headers: {'etag': '"$stored"'});
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 1);
      final first = await store.put('k', Uint8List(1), ifMatch: '"e1"');
      expect(first.etag, '"e2"');
      await store.put('k', Uint8List(1), ifMatch: '"e2"');
      expect(sent, ['"e1"', 'e1', 'e2']);
      // Someone else's write is still a conflict.
      await expectLater(store.put('k', Uint8List(1), ifMatch: '"e2"'),
          throwsA(isA<PreconditionFailed>()));
    });

    test('a cleared capability flag sends no condition and fails fast, per header',
        () async {
      var requests = 0;
      final client = MockClient((r) async {
        requests++;
        expect(r.headers.containsKey('if-none-match'), isFalse,
            reason: 'no conditional header may leave the client');
        expect(r.headers.containsKey('if-match'), isFalse);
        return http.Response('', 200, headers: {'etag': '"e"'});
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 1)
        ..supportsConditionalWrites = false
        ..supportsIfMatch = false;
      await expectLater(store.put('k', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<UnsupportedCondition>()));
      await expectLater(store.put('k', Uint8List(1), ifMatch: '"e"'),
          throwsA(isA<UnsupportedCondition>()));
      expect(requests, 0);
      await store.put('k', Uint8List(1));
      expect(requests, 1);

      // Each flag gates its own header only.
      final sent = <String>[];
      final recording = MockClient((r) async {
        sent.add(r.headers.keys.where((h) => h.startsWith('if-')).join(','));
        return http.Response('', 200, headers: {'etag': '"e"'});
      });
      final noIfNoneMatch =
          S3ObjectStore(_config(), client: recording, maxAttempts: 1)
            ..supportsConditionalWrites = false;
      await expectLater(noIfNoneMatch.put('k', Uint8List(1), ifNoneMatch: true),
          throwsA(isA<UnsupportedCondition>()));
      await noIfNoneMatch.put('k', Uint8List(1), ifMatch: '"e"');
      final noIfMatch = S3ObjectStore(_config(), client: recording, maxAttempts: 1)
        ..supportsIfMatch = false;
      await expectLater(noIfMatch.put('k', Uint8List(1), ifMatch: '"e"'),
          throwsA(isA<UnsupportedCondition>()));
      await noIfMatch.put('k', Uint8List(1), ifNoneMatch: true);
      expect(sent, ['if-match', 'if-none-match']);

      // The flags persist through the config and its JSON form.
      final cfg = _config()
          .copyWith(supportsConditionalWrites: false, supportsIfMatch: false);
      final fromConfig = S3ObjectStore(cfg, client: client);
      expect(fromConfig.supportsConditionalWrites, isFalse);
      expect(fromConfig.supportsIfMatch, isFalse);
      final back = S3Config.fromJson(
          jsonDecode(jsonEncode(cfg.toJson())) as Map<String, dynamic>);
      expect(back.supportsConditionalWrites, isFalse);
      expect(back.supportsIfMatch, isFalse);
      expect(back.toJson()['ifMatch'], isFalse);
      final legacy = S3Config.fromJson(_config().toJson()
        ..remove('conditionalWrites')
        ..remove('ifMatch'));
      expect(legacy.supportsConditionalWrites, isTrue);
      expect(legacy.supportsIfMatch, isTrue);
      expect(_config().copyWith(supportsIfMatch: false), isNot(_config()));
    });

    test('probe sends both conditions even when the flags are off and measures them apart',
        () async {
      var conditionalPuts = 0;
      var ifMatchPuts = 0;
      var enforceIfMatch = true;
      final client = MockClient((r) async {
        if (r.method == 'PUT' && r.headers.containsKey('if-none-match')) {
          conditionalPuts++;
          if (conditionalPuts == 2) {
            return http.Response(_xmlError('PreconditionFailed', 'x'), 412);
          }
        }
        if (r.method == 'PUT' && r.headers.containsKey('if-match')) {
          ifMatchPuts++;
          if (enforceIfMatch && r.headers['if-match'] != '"e"') {
            return http.Response(_xmlError('PreconditionFailed', 'x'), 412);
          }
        }
        if (r.method == 'GET' && r.url.query.contains('list-type')) {
          return http.Response(
              '<ListBucketResult><IsTruncated>false</IsTruncated></ListBucketResult>',
              200);
        }
        if (r.method == 'GET') {
          return http.Response.bytes(utf8.encode('obscura probe 0000000000000000'), 200);
        }
        return http.Response('', 200, headers: {'etag': '"e"'});
      });
      final store = S3ObjectStore(_config(),
          client: client, maxAttempts: 1, random: _ZeroRandom())
        ..supportsConditionalWrites = false
        ..supportsIfMatch = false;
      final result = await store.probe();
      expect(conditionalPuts, 2);
      // The stale value refused, then the current one taken.
      expect(ifMatchPuts, 2);
      expect(result.supportsIfNoneMatch, isTrue);
      expect(result.supportsIfMatch, isTrue);
      expect(result.message, 'bucket reachable, conditional writes supported');
      expect(store.supportsConditionalWrites, isFalse);
      expect(store.supportsIfMatch, isFalse);

      // A provider that takes the header and writes anyway has no If-Match.
      conditionalPuts = 0;
      enforceIfMatch = false;
      final ignored = await store.probe();
      expect(ignored.ok, isTrue);
      expect(ignored.supportsIfNoneMatch, isTrue);
      expect(ignored.supportsIfMatch, isFalse);
      expect(ignored.message, 'provider ignores If-Match');

      // One that refuses the current value too would fail every replace.
      final strict = MockClient((r) async {
        if (r.method == 'PUT' && r.headers.containsKey('if-match')) {
          return http.Response(_xmlError('PreconditionFailed', 'x'), 412);
        }
        if (r.method == 'PUT' && r.headers.containsKey('if-none-match')) {
          return http.Response(_xmlError('PreconditionFailed', 'x'), 412);
        }
        if (r.method == 'GET' && r.url.query.contains('list-type')) {
          return http.Response(
              '<ListBucketResult><IsTruncated>false</IsTruncated></ListBucketResult>',
              200);
        }
        if (r.method == 'GET') {
          return http.Response.bytes(utf8.encode('obscura probe 0000000000000000'), 200);
        }
        return http.Response('', 200, headers: {'etag': '"e"'});
      });
      final refusing = await S3ObjectStore(_config(),
              client: strict, maxAttempts: 1, random: _ZeroRandom())
          .probe();
      expect(refusing.supportsIfMatch, isFalse);
      expect(refusing.message, contains('provider refuses a matching If-Match'));
    });

    test('exception text carries no key and no credentials', () async {
      final s = storeWith((_) => http.Response(_xmlError('AccessDenied', 'Access Denied.'), 403));
      try {
        await s.get('files/secret-key-name');
        fail('expected a throw');
      } on StoreException catch (e) {
        expect(e.toString(), isNot(contains('secret-key-name')));
        expect(e.toString(), isNot(contains('hunter2')));
      }
    });
  });

  group('S3ObjectStore retries', () {
    test('503 and network errors are retried with backoff, then succeed', () async {
      var calls = 0;
      final client = MockClient((r) async {
        calls++;
        if (calls == 1) return http.Response(_xmlError('SlowDown', 'slow'), 503);
        if (calls == 2) throw http.ClientException('reset');
        return http.Response.bytes([7, 8, 9], 200);
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 4, random: Random(1));
      final sw = Stopwatch()..start();
      expect(await store.get('k'), [7, 8, 9]);
      expect(calls, 3);
      expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(300 + 600));
    });

    test('gives up after maxAttempts with a retryable exception', () async {
      var calls = 0;
      final client = MockClient((r) async {
        calls++;
        return http.Response('', 500);
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 2, random: Random(1));
      expect(
        () => store.get('k'),
        throwsA(isA<StoreException>().having((e) => e.retryable, 'retryable', isTrue)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(calls, 2);
    });

    test('a body that fails mid-read is a StoreNetworkFailure and retried', () async {
      var calls = 0;
      final client = MockClient.streaming((r, bodyStream) async {
        calls++;
        if (calls == 1) {
          return http.StreamedResponse(
            Stream<List<int>>.fromFutures([
              Future.value([1, 2]),
              Future.error(http.ClientException('connection reset')),
            ]),
            200,
          );
        }
        return http.StreamedResponse(Stream.value([1, 2, 3]), 200);
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 2, random: Random(1));
      expect(await store.get('k'), [1, 2, 3]);
      expect(calls, 2);

      final failing = S3ObjectStore(
        _config(),
        client: MockClient.streaming((r, b) async => http.StreamedResponse(
            Stream<List<int>>.error(http.ClientException('reset')), 200)),
        maxAttempts: 1,
      );
      await expectLater(failing.get('k'), throwsA(isA<StoreNetworkFailure>()));
      final stream = await failing.getStream('k');
      await expectLater(stream.toList(), throwsA(isA<StoreNetworkFailure>()));
    });

    test('conditional put that fails only on a retry is recovered via ETag', () async {
      final bytes = Uint8List.fromList(utf8.encode('batch'));
      final md5 = '"${crypto.md5.convert(bytes)}"';
      final methods = <String>[];
      final client = MockClient((r) async {
        methods.add(r.method);
        if (r.method == 'PUT' && methods.where((m) => m == 'PUT').length == 1) {
          throw http.ClientException('connection reset');
        }
        if (r.method == 'PUT') return http.Response(_xmlError('PreconditionFailed', 'x'), 412);
        return http.Response('', 200, headers: {'etag': md5, 'content-length': '${bytes.length}'});
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 3, random: Random(1));
      final info = await store.put('ops/d/1', bytes, ifNoneMatch: true);
      expect(info.etag, md5);
      expect(methods, ['PUT', 'PUT', 'HEAD']);

      // Another writer's object has a different ETag: still a failure.
      final other = S3ObjectStore(
        _config(),
        client: MockClient((r) async {
          if (r.method == 'PUT') return http.Response(_xmlError('PreconditionFailed', 'x'), 412);
          return http.Response('', 200, headers: {'etag': '"ffff"', 'content-length': '5'});
        }),
        maxAttempts: 3,
      );
      await expectLater(other.put('ops/d/1', bytes, ifNoneMatch: true),
          throwsA(isA<PreconditionFailed>()));
    });

    test('409 ConditionalRequestConflict on a conditional put is sent again',
        () async {
      // AWS, when another request on the key is in flight.
      var puts = 0;
      final client = MockClient((r) async {
        puts++;
        if (puts == 1) {
          return http.Response(
              _xmlError('ConditionalRequestConflict',
                  'A conflicting operation occurred. If using PutObject you can retry the request.'),
              409);
        }
        return http.Response('', 200, headers: {'etag': '"e2"'});
      });
      final store = S3ObjectStore(_config(),
          client: client, maxAttempts: 3, random: Random(1));
      final info =
          await store.put('links/l/manifest', Uint8List(1), ifMatch: '"e1"');
      expect(info.etag, '"e2"');
      expect(puts, 2);
    });

    test('4xx is not retried', () async {
      var calls = 0;
      final client = MockClient((r) async {
        calls++;
        return http.Response(_xmlError('InvalidArgument', 'bad'), 400);
      });
      final store = S3ObjectStore(_config(), client: client, maxAttempts: 4);
      await expectLater(store.get('k'), throwsA(isA<StoreException>()));
      expect(calls, 1);
    });
  });

  group('S3ObjectStore server clock', () {
    final local = DateTime.utc(2026, 10, 31, 12, 0, 0);

    test('offset follows the Date header of successful responses', () async {
      var serverTime = local.add(const Duration(minutes: 10));
      final client = MockClient((r) async => http.Response('', 200, headers: {
            'etag': '"e"',
            'content-length': '0',
            'date': _httpDate(serverTime),
          }));
      final store = S3ObjectStore(_config(), client: client, now: () => local);
      expect(store.serverTimeOffsetMs, isNull);

      await store.put('k', Uint8List.fromList([1]));
      expect(store.serverTimeOffsetMs, closeTo(600000, 1000));

      serverTime = local.subtract(const Duration(seconds: 30));
      await store.head('k');
      expect(store.serverTimeOffsetMs, closeTo(-30000, 1000));
    });

    test('a signature refused as skewed is signed again by the server clock',
        () async {
      final server = local.add(const Duration(minutes: 47));
      final dates = <String?>[];
      final client = MockClient((r) async {
        dates.add(r.headers['x-amz-date']);
        if (dates.length == 1) {
          // AWS's answer; Ceph and MinIO send the same code.
          return http.Response(
            '<?xml version="1.0" encoding="UTF-8"?><Error>'
            '<Code>RequestTimeTooSkewed</Code><Message>The difference between '
            'the request time and the current time is too large.</Message>'
            '<RequestTime>20261031T120000Z</RequestTime>'
            '<ServerTime>2026-10-31T12:47:00Z</ServerTime>'
            '<MaxAllowedSkewMilliseconds>900000</MaxAllowedSkewMilliseconds>'
            '</Error>',
            403,
            headers: {'date': _httpDate(server)},
          );
        }
        return http.Response('', 200, headers: {'etag': '"e"'});
      });
      final store = S3ObjectStore(_config(),
          client: client, now: () => local, maxAttempts: 1);
      await store.put('k', Uint8List.fromList([1]));
      expect(dates, ['20261031T120000Z', '20261031T124700Z']);
      await store.head('k');
      expect(dates.last, '20261031T124700Z');
    });

    test('an error response and a missing header leave the offset alone', () async {
      var fail = true;
      final client = MockClient((r) async {
        if (fail) {
          return http.Response(_xmlError('InternalError', 'x'), 500, headers: {
            'date': _httpDate(local.add(const Duration(hours: 5))),
          });
        }
        return http.Response('', 200, headers: {'etag': '"e"'});
      });
      final store = S3ObjectStore(_config(),
          client: client, now: () => local, maxAttempts: 1);
      await expectLater(
          store.put('k', Uint8List.fromList([1])), throwsA(isA<StoreUnavailable>()));
      expect(store.serverTimeOffsetMs, isNull);
      fail = false;
      await store.put('k', Uint8List.fromList([1]));
      expect(store.serverTimeOffsetMs, isNull);
    });
  });

  group('S3ObjectStore list and delete', () {
    test('parses ListObjectsV2 and exposes nextStartAfter', () async {
      late http.Request seen;
      final client = MockClient((r) async {
        seen = r;
        return http.Response('''
<?xml version="1.0" encoding="UTF-8"?>
<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">
  <Name>bkt</Name><Prefix>ops/</Prefix><KeyCount>3</KeyCount><MaxKeys>3</MaxKeys>
  <IsTruncated>true</IsTruncated>
  <NextContinuationToken>1ueGcxLPRx1Tr/XYExHnhbYLgveDs2J/wm36Hy4vbOwM=</NextContinuationToken>
  <Contents><Key>ops/a/000000000001</Key><LastModified>2026-10-31T10:00:00.000Z</LastModified>
    <ETag>"e1"</ETag><Size>12</Size><StorageClass>STANDARD</StorageClass></Contents>
  <Contents><Key>ops/a/0000000&amp;002 x</Key><LastModified>2026-10-31T10:00:01.000Z</LastModified>
    <ETag>"e2"</ETag><Size>34</Size></Contents>
  <CommonPrefixes><Prefix>ops/b/</Prefix></CommonPrefixes>
</ListBucketResult>''', 200);
      });
      final store = S3ObjectStore(_config(), client: client);
      final page = await store.list(prefix: 'ops/', startAfter: 'ops/0 1', maxKeys: 3, delimiter: '/');
      expect(seen.url.query, 'delimiter=%2F&list-type=2&max-keys=3&prefix=ops%2F&start-after=ops%2F0%201');
      expect(page.objects.map((o) => o.key), ['ops/a/000000000001', 'ops/a/0000000&002 x']);
      expect(page.objects.first.size, 12);
      expect(page.objects.first.etag, '"e1"');
      expect(page.objects.first.lastModified, DateTime.utc(2026, 10, 31, 10));
      expect(page.commonPrefixes, ['ops/b/']);
      expect(page.isTruncated, isTrue);
      expect(page.nextStartAfter, 'ops/b/\u{10FFFF}');
    });

    test('parses ListParts as Hetzner answers it, and its 404 for a gone '
        'upload as NoSuchUpload', () async {
      // Hetzner's answer for two parts of 1024 and 512 zero bytes, with the
      // bucket, key, upload id, owner and times replaced.
      const hetzner = '<?xml version="1.0" encoding="UTF-8"?><ListPartsResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/"><Bucket>test-bucket</Bucket><Key>files/f/original</Key><UploadId>UPLOAD-ID</UploadId><StorageClass>STANDARD</StorageClass><PartNumberMarker>0</PartNumberMarker><NextPartNumberMarker>2</NextPartNumberMarker><MaxParts>1000</MaxParts><IsTruncated>false</IsTruncated><Owner><ID>OWNER-ID</ID><DisplayName>OWNER</DisplayName></Owner><Part><LastModified>2026-11-05T00:00:00.000Z</LastModified><PartNumber>1</PartNumber><ETag>&quot;0f343b0931126a20f133d67c2b018a3b&quot;</ETag><Size>1024</Size></Part><Part><LastModified>2026-11-05T00:00:00.000Z</LastModified><PartNumber>2</PartNumber><ETag>&quot;bf619eac0cdf3f68d496ea9344137e8b&quot;</ETag><Size>512</Size></Part></ListPartsResult>';
      final client = MockClient((r) async {
        if (r.url.queryParameters['uploadId'] == 'gone') {
          return http.Response(_xmlError('NoSuchKey', 'gone'), 404);
        }
        return http.Response(hetzner, 200);
      });
      final store = S3ObjectStore(_config(), client: client);
      final parts = await store.listParts('files/f/original', 'UPLOAD-ID');
      expect([for (final p in parts) p.partNumber], [1, 2]);
      expect([for (final p in parts) p.size], [1024, 512]);
      expect(parts.first.etag, '"${crypto.md5.convert(Uint8List(1024))}"');
      await expectLater(
        store.listParts('files/f/original', 'gone'),
        throwsA(isA<StoreException>()
            .having((e) => e.code, 'code', 'NoSuchUpload')),
      );
    });

    test('deleteMany chunks at 1000 keys with Content-MD5 and XML body', () async {
      final bodies = <String>[];
      final client = MockClient((r) async {
        expect(r.url.query, 'delete');
        expect(r.headers['content-md5'], isNotNull);
        bodies.add(utf8.decode(r.bodyBytes));
        return http.Response('<DeleteResult/>', 200);
      });
      final store = S3ObjectStore(_config(), client: client);
      await store.deleteMany(List.generate(1001, (i) => 'k/$i<&>'));
      expect(bodies.length, 2);
      expect('<Object>'.allMatches(bodies[0]).length, 1000);
      expect('<Object>'.allMatches(bodies[1]).length, 1);
      expect(bodies[1], contains('<Key>k/1000&lt;&amp;></Key>'));
    });

    test('deleteMany surfaces per-key errors other than NoSuchKey', () async {
      final client = MockClient((r) async => http.Response(
          '<DeleteResult><Error><Key>a</Key><Code>AccessDenied</Code></Error>'
          '<Error><Key>b</Key><Code>NoSuchKey</Code></Error></DeleteResult>',
          200));
      final store = S3ObjectStore(_config(), client: client);
      expect(() => store.deleteMany(['a', 'b']),
          throwsA(isA<StoreException>().having((e) => e.code, 'code', 'AccessDenied')));
    });
  });

  test('parseHttpDate reads Last-Modified', () {
    expect(S3ObjectStore.parseHttpDate('Fri, 24 May 2013 00:00:00 GMT'), DateTime.utc(2013, 5, 24));
    expect(S3ObjectStore.parseHttpDate(null), isNull);
  });
}

/// Deterministic [Random] so probe keys and payloads are predictable.
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// RFC 1123 form of [t], as a `Date` header carries it.
String _httpDate(DateTime t) {
  final u = t.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${_days[u.weekday - 1]}, ${two(u.day)} ${_months[u.month - 1]} '
      '${u.year} ${two(u.hour)}:${two(u.minute)}:${two(u.second)} GMT';
}

class _ZeroRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => 0;
}
