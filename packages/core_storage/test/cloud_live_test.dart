@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import 'object_store_contract.dart';

/// The contract against a real Dropbox app folder and a real OneDrive app
/// folder. Opt-in, with an app registered at each provider:
///
///   DROPBOX_APP_KEY=... DROPBOX_REFRESH_TOKEN=... dart test test/cloud_live_test.dart
///   ONEDRIVE_CLIENT_ID=... ONEDRIVE_REFRESH_TOKEN=... dart test test/cloud_live_test.dart
///
/// `dart run tool/oauth_token.dart` gets a refresh token. Everything is
/// written under `contract/` in the app folder, and that folder is deleted
/// at the end.
void main() {
  final env = Platform.environment;
  final dropboxKey = env['DROPBOX_APP_KEY'];
  final dropboxToken = env['DROPBOX_REFRESH_TOKEN'];
  final oneDriveId = env['ONEDRIVE_CLIENT_ID'];
  final oneDriveToken = env['ONEDRIVE_REFRESH_TOKEN'];

  group('Dropbox live',
      skip: dropboxKey != null && dropboxToken != null
          ? false
          : 'set DROPBOX_APP_KEY and DROPBOX_REFRESH_TOKEN', () {
    late DropboxObjectStore store;
    final session = OAuthSession(
      tokenEndpoint: OAuthEndpoints.dropbox.token,
      clientId: dropboxKey ?? '',
      refreshToken: dropboxToken ?? '',
    );

    setUpAll(() {
      store = DropboxObjectStore(
        DropboxConfig(clientId: dropboxKey!, refreshToken: dropboxToken!),
        session: session,
      );
    });

    tearDownAll(() async {
      final res = await http.post(
        Uri.parse('https://api.dropboxapi.com/2/files/delete_v2'),
        headers: {
          'authorization': 'Bearer ${await session.accessToken()}',
          'content-type': 'application/json',
        },
        body: jsonEncode({'path': '/contract'}),
      );
      stdout.writeln('Dropbox cleanup: ${res.statusCode}');
      store.close();
    });

    objectStoreContract('Dropbox', () => store);

    test('space', () async {
      final room = await store.space();
      stdout.writeln('Dropbox space: $room');
      expect(room?.usedBytes, isNotNull);
    });
  });

  group('OneDrive live',
      skip: oneDriveId != null && oneDriveToken != null
          ? false
          : 'set ONEDRIVE_CLIENT_ID and ONEDRIVE_REFRESH_TOKEN', () {
    late OneDriveObjectStore store;
    final session = OAuthSession(
      tokenEndpoint: OAuthEndpoints.microsoftConsumers.token,
      clientId: oneDriveId ?? '',
      refreshToken: oneDriveToken ?? '',
      scopes: OneDriveObjectStore.scopes,
    );

    setUpAll(() {
      store = OneDriveObjectStore(
        OneDriveConfig(clientId: oneDriveId!, refreshToken: oneDriveToken!),
        session: session,
      );
    });

    tearDownAll(() async {
      final res = await http.delete(
        Uri.parse('https://graph.microsoft.com/v1.0/me/drive/special/'
            'approot:/contract:'),
        headers: {'authorization': 'Bearer ${await session.accessToken()}'},
      );
      stdout.writeln('OneDrive cleanup: ${res.statusCode}');
      store.close();
    });

    objectStoreContract('OneDrive', () => store);

    test('space', () async {
      stdout.writeln('OneDrive space: ${await store.space()}');
    });
  });
}
