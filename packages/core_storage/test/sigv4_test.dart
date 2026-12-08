import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

// Vectors from the AWS "Examples: Signature Calculations in AWS Signature
// Version 4 (Authorization header)" page for Amazon S3.
const _accessKey = 'AKIAIOSFODNN7EXAMPLE';
const _secretKey = 'wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY';
const _host = 'examplebucket.s3.amazonaws.com';
final _time = DateTime.utc(2013, 5, 24);

void main() {
  group('uriEncode', () {
    test('keeps unreserved characters and encodes the rest upper case', () {
      expect(SigV4.uriEncode('AZaz09-_.~'), 'AZaz09-_.~');
      expect(SigV4.uriEncode('a b+c/d*e'), 'a%20b%2Bc%2Fd%2Ae');
      expect(SigV4.uriEncode('a b+c/d', encodeSlash: false), 'a%20b%2Bc/d');
      expect(SigV4.uriEncode('✓ü'), '%E2%9C%93%C3%BC');
    });

    test('encodePath keeps separators and adds a leading slash', () {
      expect(SigV4.encodePath('bucket/te st/\$f.txt'), '/bucket/te%20st/%24f.txt');
      expect(SigV4.encodePath('/x'), '/x');
    });

    test('canonicalQuery sorts and keeps empty values', () {
      expect(SigV4.canonicalQuery({'prefix': 'J', 'max-keys': '2'}),
          'max-keys=2&prefix=J');
      expect(SigV4.canonicalQuery({'uploads': ''}), 'uploads=');
      expect(SigV4.canonicalQuery({'start-after': 'a/b c'}),
          'start-after=a%2Fb%20c');
    });
  });

  group('AWS S3 vectors', () {
    test('GET object with range', () {
      final r = SigV4.sign(
        method: 'GET',
        host: _host,
        path: '/test.txt',
        headers: {'Range': 'bytes=0-9'},
        payloadHash: SigV4.emptyPayloadHash,
        accessKey: _accessKey,
        secretKey: _secretKey,
        region: 'us-east-1',
        time: _time,
      );
      expect(
        r.canonicalRequest,
        'GET\n'
        '/test.txt\n'
        '\n'
        'host:examplebucket.s3.amazonaws.com\n'
        'range:bytes=0-9\n'
        'x-amz-content-sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855\n'
        'x-amz-date:20130524T000000Z\n'
        '\n'
        'host;range;x-amz-content-sha256;x-amz-date\n'
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        r.stringToSign,
        'AWS4-HMAC-SHA256\n'
        '20130524T000000Z\n'
        '20130524/us-east-1/s3/aws4_request\n'
        '7344ae5b7ee6c3e7e6b0fe0640412a37625d1fbfff95c48bbb2dc43964946972',
      );
      expect(r.signature,
          'f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41');
      expect(
        r.headers['authorization'],
        'AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, '
        'SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, '
        'Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41',
      );
    });

    test('PUT object', () {
      final body = utf8.encode('Welcome to Amazon S3.');
      final hash = SigV4.hexSha256(body);
      expect(hash,
          '44ce7dd67c959e0d3524ffac1771dfbba87d2b6b4b4e99e42034a8b803f8b072');
      final r = SigV4.sign(
        method: 'PUT',
        host: _host,
        path: SigV4.encodePath('test\$file.text'),
        headers: {
          'Date': 'Fri, 24 May 2013 00:00:00 GMT',
          'x-amz-storage-class': 'REDUCED_REDUNDANCY',
        },
        payloadHash: hash,
        accessKey: _accessKey,
        secretKey: _secretKey,
        region: 'us-east-1',
        time: _time,
      );
      expect(r.canonicalRequest.split('\n')[1], '/test%24file.text');
      expect(r.signature,
          '98ad721746da40c64f1a55b78f14c238d841ea1380cd77a1b5971af0ece108bd');
    });

    test('GET bucket lifecycle (empty query value)', () {
      final r = SigV4.sign(
        method: 'GET',
        host: _host,
        path: '/',
        query: {'lifecycle': ''},
        headers: const {},
        payloadHash: SigV4.emptyPayloadHash,
        accessKey: _accessKey,
        secretKey: _secretKey,
        region: 'us-east-1',
        time: _time,
      );
      expect(r.canonicalRequest.split('\n')[2], 'lifecycle=');
      expect(r.signature,
          'fea454ca298b7da1c68078a5d1bdbfbbe0d65c699e0f91ac7a200a0136783543');
    });

    test('GET bucket list objects (sorted query)', () {
      final r = SigV4.sign(
        method: 'GET',
        host: _host,
        path: '/',
        query: {'prefix': 'J', 'max-keys': '2'},
        headers: const {},
        payloadHash: SigV4.emptyPayloadHash,
        accessKey: _accessKey,
        secretKey: _secretKey,
        region: 'us-east-1',
        time: _time,
      );
      expect(r.canonicalRequest.split('\n')[2], 'max-keys=2&prefix=J');
      expect(r.signature,
          '34b48302e7b5fa45bde8084f4b7868a86f0a534bc59db6670ed5711ef69dc6f7');
    });
  });

  test('header values are trimmed and spaces collapsed', () {
    final h = SigV4.canonicalHeaders({'X-Foo': '  a   b  ', 'Bar': 'c'});
    expect(h, {'x-foo': 'a b', 'bar': 'c'});
  });
}
