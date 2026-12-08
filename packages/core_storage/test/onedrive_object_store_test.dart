import 'dart:typed_data';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

import 'recorded_http.dart';

/// Microsoft Graph answers frozen in the shapes its documentation shows, for
/// every call the store makes, including throttling and the errors it maps.
const _graph = 'https://graph.microsoft.com/v1.0';
const _root = '$_graph/me/drive/special/approot';
const _token = 'https://login.microsoftonline.com/consumers/oauth2/v2.0/token';
const _upload = 'https://sn3302.up.1drv.com/up/fe6987415ace7X4e1eF866337';
const _download =
    'https://public.bn1303.livefilestore.com/y2m-download-url-for-the-item';

Map<String, dynamic> _item(String name, {int size = 128, String etag = '"{A1B2C3D4-0000-0000-0000-000000000000},2"'}) => {
      'id': '912310013A123',
      'name': name,
      'size': size,
      'eTag': etag,
      'cTag': '"c:{A1B2C3D4-0000-0000-0000-000000000000},2"',
      'lastModifiedDateTime': '2026-11-04T10:00:00Z',
      'file': {
        'mimeType': 'application/octet-stream',
        'hashes': {'quickXorHash': 'AAAAAAAAAAAAAAAAAAAAAAAAAAA='},
      },
    };

Map<String, dynamic> _folder(String name, {int size = 0, int childCount = 0}) => {
      'id': '912310013A124',
      'name': name,
      'size': size,
      'eTag': '"{F0000000-0000-0000-0000-000000000000},1"',
      'lastModifiedDateTime': '2026-11-04T10:00:00Z',
      'folder': {'childCount': childCount},
    };

Map<String, dynamic> _error(String code, String message) => {
      'error': {
        'code': code,
        'message': message,
        'innerError': {
          'date': '2026-11-04T10:00:00',
          'request-id': '00000000-0000-0000-0000-000000000000',
        },
      },
    };

void main() {
  late RecordedHttp fake;
  late OneDriveObjectStore store;
  late List<String> rotated;

  setUp(() {
    fake = RecordedHttp();
    fake.on('POST $_token', [
      Answer(200, {
        'token_type': 'Bearer',
        'scope': 'Files.ReadWrite.AppFolder',
        'expires_in': 3600,
        'ext_expires_in': 3600,
        'access_token': 'EwBwA8l6BAAUrotated-access',
        'refresh_token': 'M.C107_rotated-refresh',
      }),
    ]);
    rotated = [];
    store = OneDriveObjectStore(
      const OneDriveConfig(clientId: 'client-guid', refreshToken: 'M.C107_first'),
      client: fake.client,
      onRefreshToken: rotated.add,
    );
  });

  group('tokens', () {
    test('refresh sends the scopes and keeps the rotated refresh token',
        () async {
      fake.on('GET $_root:/files/a/meta:', [Answer(200, _item('meta'))]);
      await store.head('files/a/meta');
      final form = fake.to('POST $_token').single.form;
      expect(form['grant_type'], 'refresh_token');
      expect(form['client_id'], 'client-guid');
      expect(form['refresh_token'], 'M.C107_first');
      expect(form['scope'], 'Files.ReadWrite.AppFolder offline_access');
      expect(rotated, ['M.C107_rotated-refresh']);
      expect(store.refreshToken, 'M.C107_rotated-refresh');
    });

    test('a 401 refreshes once and sends again', () async {
      fake.on('GET $_root:/k:', [
        Answer(401, _error('InvalidAuthenticationToken',
            'Access token has expired or is not yet valid.')),
        Answer(200, _item('k')),
      ]);
      expect(await store.head('k'), isNotNull);
      expect(fake.to('POST $_token'), hasLength(2));
    });

    test('an expired grant is OAuthRefused', () async {
      fake.on('POST $_token', [
        Answer(400, {
          'error': 'invalid_grant',
          'error_description': 'AADSTS70000: The provided value for the '
              "'code' parameter is not valid.",
          'error_codes': [70000],
        }),
      ]);
      await expectLater(store.head('k'),
          throwsA(isA<OAuthRefused>().having((e) => e.code, 'code', 'invalid_grant')));
    });
  });

  group('writes', () {
    test('an unconditional small write is one PUT that replaces', () async {
      fake.on('PUT $_root:/files/a/thumb_s:/content', [
        Answer(201, _item('thumb_s', size: 3)),
      ]);
      final info = await store.put('files/a/thumb_s', Uint8List.fromList([1, 2, 3]));
      expect(info.size, 3);
      expect(info.etag, '"{A1B2C3D4-0000-0000-0000-000000000000},2"');
      final s = fake.to('PUT $_root:/files/a/thumb_s:/content').single;
      expect(s.url.queryParameters['@microsoft.graph.conflictBehavior'], 'replace');
      expect(s.headers['authorization'], 'Bearer EwBwA8l6BAAUrotated-access');
    });

    test('a conditional create goes through an upload session that fails '
        'on a conflict', () async {
      fake.on('POST $_root:/ops/dev/000000000001:/createUploadSession', [
        Answer(200, {
          'uploadUrl': _upload,
          'expirationDateTime': '2026-11-05T09:21:55.523Z',
        }),
      ]);
      fake.on('PUT $_upload', [Answer(201, _item('000000000001', size: 5))]);
      final info = await store.put('ops/dev/000000000001', Uint8List(5),
          ifNoneMatch: true);
      expect(info.size, 5);
      final created = fake
          .to('POST $_root:/ops/dev/000000000001:/createUploadSession')
          .single;
      expect(created.json, {
        'item': {'@microsoft.graph.conflictBehavior': 'fail'},
      });
      final put = fake.to('PUT $_upload').single;
      expect(put.headers['content-range'], 'bytes 0-4/5');
      expect(put.headers.containsKey('authorization'), isFalse);

      fake.on('PUT $_upload', [
        Answer(409, _error('nameAlreadyExists',
            'Another file exists with the same name as the uploaded session.')),
      ]);
      fake.on('DELETE $_upload', [Answer(204, null)]);
      await expectLater(
        store.put('ops/dev/000000000001', Uint8List(5), ifNoneMatch: true),
        throwsA(isA<PreconditionFailed>()),
      );
    });

    test('If-Match goes on the session; a stale eTag is PreconditionFailed',
        () async {
      fake.on('POST $_root:/keys/bundle.v1:/createUploadSession', [
        Answer(412, _error('preconditionFailed',
            'ETag does not match current item\'s value')),
      ]);
      await expectLater(
        store.put('keys/bundle.v1', Uint8List(3), ifMatch: '"{X},1"'),
        throwsA(isA<PreconditionFailed>()),
      );
      final s = fake.to('POST $_root:/keys/bundle.v1:/createUploadSession').single;
      expect(s.headers['if-match'], '"{X},1"');
      expect(s.json['item']['@microsoft.graph.conflictBehavior'], 'replace');
    });

    test('a large write goes in 320 KiB-aligned fragments and resumes after '
        'a 416', () async {
      const frag = OneDriveObjectStore.fragmentSize;
      final total = 2 * frag + 10;
      fake.on('POST $_root:/files/a/original:/createUploadSession',
          [Answer(200, {'uploadUrl': _upload})]);
      fake.on('PUT $_upload', [
        Answer(202, {
          'expirationDateTime': '2026-11-05T09:21:55.523Z',
          'nextExpectedRanges': ['$frag-'],
        }),
        Answer(416, _error('invalidRange', 'Fragment overlaps a range.')),
        Answer(201, _item('original', size: total)),
      ]);
      fake.on('GET $_upload', [
        Answer(200, {
          'expirationDateTime': '2026-11-05T09:21:55.523Z',
          'nextExpectedRanges': ['${2 * frag}-${total - 1}'],
        }),
      ]);
      final info = await store.put('files/a/original', Uint8List(total));
      expect(info.size, total);
      expect(frag % (320 * 1024), 0);
      expect(fake.to('PUT $_upload').map((s) => s.headers['content-range']), [
        'bytes 0-${frag - 1}/$total',
        'bytes $frag-${2 * frag - 1}/$total',
        'bytes ${2 * frag}-${total - 1}/$total',
      ]);
    });

    test('an expired session is NoSuchUpload; a full drive is StoreFull',
        () async {
      fake.on('POST $_root:/a:/createUploadSession',
          [Answer(200, {'uploadUrl': _upload})]);
      fake.on('PUT $_upload', [
        Answer(404, _error('itemNotFound', 'The upload session was not found')),
      ]);
      fake.on('DELETE $_upload', [Answer(204, null)]);
      await expectLater(
        store.put('a', Uint8List(4), ifNoneMatch: true),
        throwsA(isA<StoreException>().having((e) => e.code, 'code', 'NoSuchUpload')),
      );
      fake.on('PUT $_root:/b:/content', [
        Answer(507, _error('quotaLimitReached', 'Insufficient Space Available')),
      ]);
      await expectLater(store.put('b', Uint8List(4)), throwsA(isA<StoreFull>()));
    });

    test('429 and 503 with Retry-After are waited out', () async {
      fake.on('PUT $_root:/a:/content', [
        Answer(429, _error('activityLimitReached', 'The app or user has been throttled.'),
            headers: {'retry-after': '0'}),
        Answer(503, _error('serviceNotAvailable', 'Service unavailable.'),
            headers: {'retry-after': '0'}),
        Answer(200, _item('a', size: 1)),
      ]);
      expect((await store.put('a', Uint8List(1))).size, 1);
      expect(fake.to('PUT $_root:/a:/content'), hasLength(3));
    });
  });

  group('reads', () {
    test('content redirects to a download URL that takes the range without '
        'the token', () async {
      fake.on('GET $_root:/files/a/original:/content', [
        Answer(302, null, headers: {'location': _download}),
      ]);
      fake.on('GET $_download', [
        Answer(206, [7, 8, 9], headers: {'content-type': 'application/octet-stream'}),
      ]);
      expect(await store.get('files/a/original', start: 100, end: 102), [7, 8, 9]);
      final d = fake.to('GET $_download').single;
      expect(d.headers['range'], 'bytes=100-102');
      expect(d.headers.containsKey('authorization'), isFalse);
    });

    test('getWithInfo takes the eTag and download URL from the item', () async {
      fake.on('GET $_root:/files/a/meta:', [
        Answer(200, {
          ..._item('meta', size: 3),
          '@microsoft.graph.downloadUrl': _download,
        }),
      ]);
      fake.on('GET $_download', [Answer(200, [1, 2, 3], headers: {'content-type': 'application/octet-stream'})]);
      final data = await store.getWithInfo('files/a/meta');
      expect(data.bytes, [1, 2, 3]);
      expect(data.etag, '"{A1B2C3D4-0000-0000-0000-000000000000},2"');
    });

    test('itemNotFound is ObjectNotFound, and null on head; a folder is no '
        'object', () async {
      final missing = Answer(404, _error('itemNotFound', 'Item does not exist'));
      fake.on('GET $_root:/nope:/content', [missing]);
      fake.on('GET $_root:/nope:', [missing]);
      fake.on('GET $_root:/files:', [Answer(200, _folder('files', childCount: 3))]);
      await expectLater(store.get('nope'), throwsA(isA<ObjectNotFound>()));
      expect(await store.head('nope'), isNull);
      expect(await store.head('files'), isNull);
    });
  });

  group('listing', () {
    test('children across pages, folders by what their facets say', () async {
      const next =
          '$_root:/ops:/children?\$skiptoken=Paged%3dTRUE%26p_SortBehavior%3d0';
      fake.on('GET $_root:/ops:/children', [
        Answer(200, {
          'value': [
            _folder('dev2', size: 0, childCount: 0),
            _folder('dev1', size: 520, childCount: 2),
            _item('=43ase'),
          ],
          '@odata.nextLink': next,
        }),
        Answer(200, {
          'value': [_item('README.md')],
        }),
      ]);
      final grouped = await store.list(prefix: 'ops/', delimiter: '/');
      expect(grouped.commonPrefixes, ['ops/dev1/']);
      expect(grouped.objects.map((o) => o.key), ['ops/Case']);
      final pages = fake.to('GET $_root:/ops:/children');
      expect(pages.first.url.queryParameters[r'$top'], '1000');
      expect(pages.last.url, Uri.parse(next));
    });

    test('a missing folder lists empty', () async {
      fake.on('GET $_root/children',
          [Answer(404, _error('itemNotFound', 'Item does not exist'))]);
      expect((await store.list(prefix: '')).objects, isEmpty);
    });
  });

  group('deletes', () {
    test('one item: 404 is fine', () async {
      fake.on('DELETE $_root:/gone:', [Answer(404, _error('itemNotFound', 'x'))]);
      await store.delete('gone');
    });

    test(r'many go as $batch, throttled ones again after their wait', () async {
      fake.on('POST $_graph/\$batch', [
        Answer(200, {
          'responses': [
            {'id': '0', 'status': 204, 'headers': {}},
            {'id': '1', 'status': 404, 'body': _error('itemNotFound', 'x')},
            {
              'id': '2',
              'status': 429,
              'headers': {'Retry-After': '0'},
              'body': _error('activityLimitReached', 'throttled'),
            },
          ],
        }),
        Answer(200, {
          'responses': [
            {'id': '0', 'status': 204},
          ],
        }),
      ]);
      await store.deleteMany(['a', 'b', 'c']);
      final batches = fake.to('POST $_graph/\$batch');
      expect(batches, hasLength(2));
      expect(batches.first.json['requests'][2],
          {'id': '2', 'method': 'DELETE', 'url': '/me/drive/special/approot:/c:'});
      expect(batches.last.json['requests'], [
        {'id': '0', 'method': 'DELETE', 'url': '/me/drive/special/approot:/c:'},
      ]);
    });

    test(r'a refused delete in a $batch is an error', () async {
      fake.on('POST $_graph/\$batch', [
        Answer(200, {
          'responses': [
            {'id': '0', 'status': 403, 'body': _error('accessDenied', 'x')},
          ],
        }),
      ]);
      await expectLater(store.deleteMany(['a']), throwsA(isA<StoreAuthFailure>()));
    });
  });

  group('space', () {
    test('the drive quota', () async {
      fake.on('GET $_graph/me/drive', [
        Answer(200, {
          'quota': {
            'deleted': 256938,
            'remaining': 1099217021184,
            'state': 'normal',
            'total': 1099511627776,
            'used': 294349654,
          },
        }),
      ]);
      final room = await store.space();
      expect(room!.usedBytes, 294349654);
      expect(room.freeBytes, 1099217021184);
    });

    test('null where the app folder permission does not reach the drive',
        () async {
      fake.on('GET $_graph/me/drive', [Answer(403, _error('accessDenied', 'x'))]);
      expect(await store.space(), isNull);
    });
  });

  test('multipart is refused: fragments must arrive in order', () async {
    await expectLater(
      store.createMultipartUpload('k'),
      throwsA(isA<StoreException>().having((e) => e.code, 'code', 'NotImplemented')),
    );
  });
}
