import 'dart:convert';
import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

import 'recorded_http.dart';

/// Dropbox API v2 answers frozen in the shapes its documentation shows, for
/// every route the store calls, including the errors it maps.
const _api = 'https://api.dropboxapi.com/2';
const _content = 'https://content.dropboxapi.com/2';
const _token = 'https://api.dropboxapi.com/oauth2/token';

Map<String, dynamic> _file(String pathLower, {int size = 7212, String rev = 'a1c10ce0dd78'}) => {
      '.tag': 'file',
      'name': pathLower.split('/').last,
      'id': 'id:a4ayc_80_OEAAAAAAAAAXw',
      'client_modified': '2015-05-12T15:50:38Z',
      'server_modified': '2015-05-12T15:50:38Z',
      'rev': rev,
      'size': size,
      'path_lower': pathLower,
      'path_display': pathLower,
      'is_downloadable': true,
      'content_hash':
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    };

Map<String, dynamic> _folder(String pathLower) => {
      '.tag': 'folder',
      'name': pathLower.split('/').last,
      'id': 'id:a4ayc_80_OEAAAAAAAAAXz',
      'path_lower': pathLower,
      'path_display': pathLower,
    };

Map<String, dynamic> _err(String summary, Map<String, dynamic> error) =>
    {'error_summary': summary, 'error': error};

final _tokenAnswer = Answer(200, {
  'access_token': 'sl.fresh-access-token',
  'token_type': 'bearer',
  'expires_in': 14400,
});

void main() {
  late RecordedHttp fake;
  late DropboxObjectStore store;
  late List<String> rotated;

  setUp(() {
    fake = RecordedHttp();
    fake.on('POST $_token', [_tokenAnswer]);
    rotated = [];
    store = DropboxObjectStore(
      const DropboxConfig(clientId: 'appkey123', refreshToken: 'refresh-1'),
      client: fake.client,
      onRefreshToken: rotated.add,
      deletePollInterval: Duration.zero,
    );
  });

  group('tokens', () {
    test('the first request refreshes, and a 401 expired token refreshes again',
        () async {
      fake.on('POST $_api/files/get_metadata', [
        Answer(401, _err('expired_access_token/..',
            {'.tag': 'expired_access_token'})),
        Answer(200, _file('/files/a/meta', size: 12)),
      ]);
      final info = await store.head('files/a/meta');
      expect(info!.size, 12);
      final refreshes = fake.to('POST $_token');
      expect(refreshes, hasLength(2));
      expect(refreshes.first.form, {
        'grant_type': 'refresh_token',
        'client_id': 'appkey123',
        'refresh_token': 'refresh-1',
      });
      expect(fake.to('POST $_api/files/get_metadata').last.headers['authorization'],
          'Bearer sl.fresh-access-token');
      expect(rotated, isEmpty, reason: 'Dropbox keeps its refresh token');
    });

    test('a revoked refresh token is a StoreAuthFailure with invalid_grant',
        () async {
      fake.on('POST $_token', [
        Answer(400, {
          'error': 'invalid_grant',
          'error_description': 'refresh token is invalid or revoked',
        }),
      ]);
      fake.on('POST $_api/files/get_metadata', [Answer(200, _file('/k'))]);
      await expectLater(
        store.head('k'),
        throwsA(isA<OAuthRefused>().having((e) => e.code, 'code', 'invalid_grant')),
      );
    });

    test('missing scope is a StoreAuthFailure naming it', () async {
      fake.on('POST $_api/files/get_metadata', [
        Answer(401, _err('missing_scope/..', {
          '.tag': 'missing_scope',
          'required_scope': 'files.metadata.read',
        })),
      ]);
      await expectLater(
        store.head('k'),
        throwsA(isA<StoreAuthFailure>()
            .having((e) => e.code, 'code', 'missing_scope')),
      );
    });
  });

  group('upload', () {
    test('a conditional create is mode add with strict conflicts', () async {
      fake.on('POST $_content/files/upload',
          [Answer(200, _file('/ops/dev/000000000001', size: 3, rev: '015f'))]);
      final info = await store.put('ops/dev/000000000001',
          Uint8List.fromList([1, 2, 3]),
          ifNoneMatch: true);
      expect(info.etag, '015f');
      expect(info.size, 3);
      final s = fake.to('POST $_content/files/upload').single;
      expect(s.arg['path'], '/ops/dev/000000000001');
      expect(s.arg['mode'], 'add');
      expect(s.arg['autorename'], false);
      expect(s.arg['strict_conflict'], true);
      expect(s.arg['content_hash'], DropboxObjectStore.contentHash(s.body));
      expect(s.headers['content-type'], 'application/octet-stream');
      expect(s.body, [1, 2, 3]);
    });

    test('a conditional replace is mode update with the rev', () async {
      fake.on('POST $_content/files/upload',
          [Answer(200, _file('/keys/bundle.v1', rev: '0160'))]);
      await store.put('keys/bundle.v1', Uint8List(4), ifMatch: '015f');
      final arg = fake.to('POST $_content/files/upload').single.arg;
      expect(arg['mode'], {'.tag': 'update', 'update': '015f'});
    });

    test('path/conflict is PreconditionFailed for either condition', () async {
      final conflict = Answer(409, _err('path/conflict/file/..', {
        '.tag': 'path',
        'reason': {
          '.tag': 'conflict',
          'conflict': {'.tag': 'file'},
        },
        'upload_session_id': 'AAAAAAAAAAAAAAA',
      }));
      fake.on('POST $_content/files/upload', [conflict]);
      await expectLater(
        store.put('a', Uint8List(1), ifNoneMatch: true),
        throwsA(isA<PreconditionFailed>()),
      );
      await expectLater(
        store.put('a', Uint8List(1), ifMatch: '015f'),
        throwsA(isA<PreconditionFailed>()),
      );
    });

    test('insufficient_space is StoreFull', () async {
      fake.on('POST $_content/files/upload', [
        Answer(409, _err('path/insufficient_space/..', {
          '.tag': 'path',
          'reason': {'.tag': 'insufficient_space'},
          'upload_session_id': 'AAAAAAAAAAAAAAA',
        })),
      ]);
      await expectLater(
        store.put('files/a/original', Uint8List(10)),
        throwsA(isA<StoreFull>()),
      );
    });

    test('429 with Retry-After and 503 are retried', () async {
      fake.on('POST $_content/files/upload', [
        Answer(429, _err('too_many_write_operations/..', {
          'reason': {'.tag': 'too_many_write_operations'},
          'retry_after': 0,
        }), headers: {'retry-after': '0'}),
        Answer(503, 'Service Unavailable', headers: {'content-type': 'text/plain'}),
        Answer(200, _file('/a', size: 1)),
      ]);
      final info = await store.put('a', Uint8List(1));
      expect(info.size, 1);
      expect(fake.to('POST $_content/files/upload'), hasLength(3));
    });

    test('a Retry-After past the limit ends the retries', () async {
      fake.on('POST $_content/files/upload', [
        Answer(429, _err('too_many_requests/..', {
          'reason': {'.tag': 'too_many_requests'},
          'retry_after': 300,
        }), headers: {'retry-after': '300'}),
      ]);
      await expectLater(store.put('a', Uint8List(1)),
          throwsA(isA<StoreUnavailable>()));
      expect(fake.to('POST $_content/files/upload'), hasLength(1));
    });

    test('keys reach Dropbox as lower-case names', () async {
      fake.on('POST $_content/files/upload', [Answer(200, _file('/x'))]);
      await store.put('Links/A b.bin', Uint8List(1));
      expect(fake.to('POST $_content/files/upload').single.arg['path'],
          '/=4cinks/=41=20b.bin');
    });
  });

  group('download and metadata', () {
    test('a range goes as a Range header; the result header gives the rev',
        () async {
      fake.on('POST $_content/files/download', [
        Answer(206, [5, 6, 7], headers: {
          'content-type': 'application/octet-stream',
          'dropbox-api-result': jsonEncode(_file('/files/a/original', size: 100)),
        }),
      ]);
      final data =
          await store.getWithInfo('files/a/original', start: 10, end: 12);
      expect(data.bytes, [5, 6, 7]);
      expect(data.info.size, 3);
      expect(data.etag, 'a1c10ce0dd78');
      final s = fake.to('POST $_content/files/download').single;
      expect(s.headers['range'], 'bytes=10-12');
      expect(s.arg, {'path': '/files/a/original'});
    });

    test('path/not_found is ObjectNotFound on reads and null on head',
        () async {
      final missing = Answer(409, _err('path/not_found/..', {
        '.tag': 'path',
        'path': {'.tag': 'not_found'},
      }));
      fake.on('POST $_content/files/download', [missing]);
      fake.on('POST $_api/files/get_metadata', [missing]);
      await expectLater(store.get('nope'), throwsA(isA<ObjectNotFound>()));
      await expectLater(store.getStream('nope'), throwsA(isA<ObjectNotFound>()));
      expect(await store.head('nope'), isNull);
    });

    test('a folder at a key is no object', () async {
      fake.on('POST $_api/files/get_metadata', [Answer(200, _folder('/files'))]);
      expect(await store.head('files'), isNull);
    });
  });

  group('listing', () {
    test('a recursive listing across pages, in key order, without foreign '
        'names', () async {
      fake.on('POST $_api/files/list_folder', [
        Answer(200, {
          'entries': [
            _folder('/ops'),
            _folder('/ops/dev'),
            _file('/ops/dev/000000000002', size: 2),
            _file('/ops/dev/=43ase'),
            {'.tag': 'deleted', 'name': 'x', 'path_lower': '/ops/dev/x', 'path_display': '/ops/dev/x'},
          ],
          'cursor': 'ZtkX9_EHj3x7PMkVuFIhwKYXEpwpLwyxp9vMKomUhllil9q7eWiAu',
          'has_more': true,
        }),
      ]);
      fake.on('POST $_api/files/list_folder/continue', [
        Answer(200, {
          'entries': [
            _file('/ops/dev/000000000001', size: 1),
            {
              ..._file('/ops/dev/readme.txt'),
              'path_display': '/ops/dev/README.txt',
            },
          ],
          'cursor': 'ZtkX9_EHj3x7PMkVuFIhwKYXEpwpLwyxp9vMKomUhllil9q7eWiAv',
          'has_more': false,
        }),
      ]);
      final page = await store.list(prefix: 'ops/');
      expect(page.objects.map((o) => o.key),
          ['ops/dev/000000000001', 'ops/dev/000000000002', 'ops/dev/Case']);
      expect(page.objects.first.etag, 'a1c10ce0dd78');
      final first = fake.to('POST $_api/files/list_folder').single.json;
      expect(first['path'], '/ops');
      expect(first['recursive'], true);
      expect(fake.to('POST $_api/files/list_folder/continue').single.json,
          {'cursor': 'ZtkX9_EHj3x7PMkVuFIhwKYXEpwpLwyxp9vMKomUhllil9q7eWiAu'});

      final after = await store.list(
          prefix: 'ops/dev/', startAfter: 'ops/dev/000000000001', maxKeys: 1);
      expect(after.objects.map((o) => o.key), ['ops/dev/000000000002']);
      expect(after.isTruncated, isTrue);
      final grouped = await store.list(prefix: 'ops/', delimiter: '/');
      expect(grouped.commonPrefixes, ['ops/dev/']);
    });

    test('the root lists with an empty path; a missing folder is empty',
        () async {
      fake.on('POST $_api/files/list_folder', [
        Answer(409, _err('path/not_found/..', {
          '.tag': 'path',
          'path': {'.tag': 'not_found'},
        })),
      ]);
      expect((await store.list(prefix: 'snap')).objects, isEmpty);
      expect(fake.to('POST $_api/files/list_folder').single.json['path'], '');
    });
  });

  group('delete and copy', () {
    test('deleting a missing path is fine', () async {
      fake.on('POST $_api/files/delete_v2', [
        Answer(409, _err('path_lookup/not_found/..', {
          '.tag': 'path_lookup',
          'path_lookup': {'.tag': 'not_found'},
        })),
      ]);
      await store.delete('gone');
    });

    test('delete_batch polls its job and ignores not_found', () async {
      fake.on('POST $_api/files/delete_batch', [
        Answer(200, {'.tag': 'async_job_id', 'async_job_id': 'dbjid:AAAAAAAAA'}),
      ]);
      fake.on('POST $_api/files/delete_batch/check', [
        Answer(200, {'.tag': 'in_progress'}),
        Answer(200, {
          '.tag': 'complete',
          'entries': [
            {'.tag': 'success', 'metadata': _file('/a')},
            {
              '.tag': 'failure',
              'failure': {
                '.tag': 'path_lookup',
                'path_lookup': {'.tag': 'not_found'},
              },
            },
          ],
        }),
      ]);
      await store.deleteMany(['a', 'b']);
      expect(fake.to('POST $_api/files/delete_batch').single.json['entries'],
          [{'path': '/a'}, {'path': '/b'}]);
      expect(fake.to('POST $_api/files/delete_batch/check').last.json,
          {'async_job_id': 'dbjid:AAAAAAAAA'});
    });

    test('a failed entry in a batch is an error', () async {
      fake.on('POST $_api/files/delete_batch', [
        Answer(200, {
          '.tag': 'complete',
          'entries': [
            {
              '.tag': 'failure',
              'failure': {'.tag': 'path_write', 'path_write': {'.tag': 'disallowed_name'}},
            },
          ],
        }),
      ]);
      await expectLater(store.deleteMany(['a']), throwsA(isA<StoreException>()));
    });

    test('copy over an existing key replaces it; a missing source is '
        'ObjectNotFound', () async {
      fake.on('POST $_api/files/copy_v2', [
        Answer(409, _err('to/conflict/file/..', {
          '.tag': 'to',
          'to': {'.tag': 'conflict', 'conflict': {'.tag': 'file'}},
        })),
        Answer(200, {'metadata': _file('/b', size: 9)}),
      ]);
      fake.on('POST $_api/files/delete_v2', [Answer(200, {'metadata': _file('/b')})]);
      final info = await store.copy('a', 'b');
      expect(info.size, 9);
      expect(fake.to('POST $_api/files/delete_v2'), hasLength(1));

      fake.on('POST $_api/files/copy_v2', [
        Answer(409, _err('from_lookup/not_found/..', {
          '.tag': 'from_lookup',
          'from_lookup': {'.tag': 'not_found'},
        })),
      ]);
      await expectLater(store.copy('x', 'y'), throwsA(isA<ObjectNotFound>()));
    });
  });

  group('space', () {
    test('individual allocation', () async {
      fake.on('POST $_api/users/get_space_usage', [
        Answer(200, {
          'used': 314159265,
          'allocation': {'.tag': 'individual', 'allocated': 10000000000},
        }),
      ]);
      final room = await store.space();
      expect(room!.usedBytes, 314159265);
      expect(room.freeBytes, 10000000000 - 314159265);
    });

    test('team allocation with a per-member limit', () async {
      final room = parseDropboxSpace(utf8.encode(jsonEncode({
        'used': 1000,
        'allocation': {
          '.tag': 'team',
          'used': 50000,
          'allocated': 100000,
          'user_within_team_space_allocated': 3000,
          'user_within_team_space_limit_type': {'.tag': 'stop_sync'},
          'user_within_team_space_used_cached': 1000,
        },
      })));
      expect(room!.usedBytes, 1000);
      expect(room.freeBytes, 2000);
    });
  });

  group('upload sessions', () {
    test('multipart is a concurrent session, parts at their offsets', () async {
      fake.on('POST $_content/files/upload_session/start',
          [Answer(200, {'session_id': '1234faaf0678bcde'})]);
      fake.on('POST $_content/files/upload_session/append_v2', [Answer(200, 'null')]);
      fake.on('POST $_content/files/upload_session/finish', [
        Answer(200, _file('/files/a/original',
            size: 2 * DropboxObjectStore.partSize + 5)),
      ]);
      const size = DropboxObjectStore.partSize;
      final id = await store.createMultipartUpload('files/a/original');
      expect(fake.to('POST $_content/files/upload_session/start').single.arg,
          {'close': false, 'session_type': 'concurrent'});
      final p2 = await store.uploadPart('files/a/original', id, 2, Uint8List(size));
      final p3 = await store.uploadPart('files/a/original', id, 3, Uint8List(5));
      final p1 = await store.uploadPart('files/a/original', id, 1, Uint8List(size));
      final appends = fake.to('POST $_content/files/upload_session/append_v2');
      expect(appends.map((s) => s.arg['cursor']['offset']), [size, 2 * size, 0]);
      expect(appends.map((s) => s.arg['close']), [false, true, false]);
      expect(appends.first.arg['cursor']['session_id'], '1234faaf0678bcde');

      await expectLater(
        store.completeMultipartUpload('files/a/original', id,
            [p1, const PartEtag(2, '"00000000000000000000000000000000"'), p3]),
        throwsA(isA<StoreException>().having((e) => e.code, 'code', 'InvalidPart')),
      );
      final info =
          await store.completeMultipartUpload('files/a/original', id, [p1, p2, p3]);
      expect(info.size, 2 * size + 5);
      final finish = fake.to('POST $_content/files/upload_session/finish').single.arg;
      expect(finish['cursor'], {'session_id': '1234faaf0678bcde', 'offset': 2 * size + 5});
      expect(finish['commit']['path'], '/files/a/original');
      expect(finish['commit']['mode'], 'overwrite');
      expect(fake.to('POST $_content/files/upload_session/append_v2'), hasLength(3),
          reason: 'the last part closed the session');
    });

    test('a part longer than the part size is refused before sending',
        () async {
      await expectLater(
        store.uploadPart('k', 'c${DropboxObjectStore.partSize}.s', 1,
            Uint8List(DropboxObjectStore.partSize + 1)),
        throwsA(isA<StoreException>().having((e) => e.code, 'code', 'InvalidPart')),
      );
    });

    test('a session Dropbox no longer has is NoSuchUpload', () async {
      fake.on('POST $_content/files/upload_session/append_v2', [
        Answer(409, _err('not_found/..', {'.tag': 'not_found'})),
      ]);
      await expectLater(
        store.uploadPart('k', 'c${DropboxObjectStore.partSize}.s', 1, Uint8List(3)),
        throwsA(isA<StoreException>().having((e) => e.code, 'code', 'NoSuchUpload')),
      );
    });

    test('finish with bytes missing is InvalidPart', () async {
      fake.on('POST $_content/files/upload_session/finish', [
        Answer(409, _err('lookup_failed/incorrect_offset/..', {
          '.tag': 'lookup_failed',
          'lookup_failed': {'.tag': 'incorrect_offset', 'correct_offset': 3},
        })),
      ]);
      await expectLater(
        store.completeMultipartUpload('k', 'c${DropboxObjectStore.partSize}.s',
            [const PartEtag(1, '"dbx-1-5"')]),
        throwsA(isA<StoreException>().having((e) => e.code, 'code', 'InvalidPart')),
      );
    });

    test('a stream resumes where incorrect_offset says', () async {
      final bytes = Uint8List.fromList(List.generate(40, (i) => i));
      fake.on('POST $_content/files/upload_session/start',
          [Answer(200, {'session_id': 'seq-session'})]);
      fake.on('POST $_content/files/upload_session/append_v2', [
        Answer(409, _err('incorrect_offset/..',
            {'.tag': 'incorrect_offset', 'correct_offset': 25})),
        Answer(200, 'null'),
      ]);
      fake.on('POST $_content/files/upload_session/finish',
          [Answer(200, _file('/big', size: 40))]);
      final opened = <int>[];
      final info = await store.putStream('big', 40, (start) {
        opened.add(start);
        return Stream.value(bytes.sublist(start));
      }, ifNoneMatch: true);
      expect(info.size, 40);
      expect(opened, [0, 25]);
      final appends = fake.to('POST $_content/files/upload_session/append_v2');
      expect(appends.last.arg['cursor'], {'session_id': 'seq-session', 'offset': 25});
      expect(appends.last.body, bytes.sublist(25));
      final finish = fake.to('POST $_content/files/upload_session/finish').single.arg;
      expect(finish['commit']['mode'], 'add');
      expect(finish['commit']['strict_conflict'], true);
    });
  });
}
