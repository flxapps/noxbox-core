// Gets a refresh token for the live store tests, through the same sign-in the
// app does: PKCE in the browser, back to a listener on this machine.
//
//   dart run tool/oauth_token.dart dropbox <app key>
//   dart run tool/oauth_token.dart onedrive <application (client) id>
//
// Prints the refresh token, and nothing else, on stdout.

import 'dart:io';

import 'package:core_storage/core_storage.dart';

const _port = 47815;
const _path = '/oauth';
const _redirect = 'http://localhost:$_port$_path';

Future<void> main(List<String> args) async {
  if (args.length != 2 || !const {'dropbox', 'onedrive'}.contains(args[0])) {
    stderr.writeln('usage: dart run tool/oauth_token.dart dropbox|onedrive <client id>');
    exitCode = 64;
    return;
  }
  final dropbox = args[0] == 'dropbox';
  final clientId = args[1];
  final endpoints =
      dropbox ? OAuthEndpoints.dropbox : OAuthEndpoints.microsoftConsumers;
  final scopes = dropbox
      ? const [
          'account_info.read',
          'files.metadata.read',
          'files.metadata.write',
          'files.content.read',
          'files.content.write',
        ]
      : OneDriveObjectStore.scopes;
  final pkce = PkcePair.generate();
  final state = randomOAuthState();
  final url = endpoints.authorize.replace(queryParameters: {
    'client_id': clientId,
    'response_type': 'code',
    'redirect_uri': _redirect,
    'scope': scopes.join(' '),
    'state': state,
    'code_challenge': pkce.challenge,
    'code_challenge_method': 'S256',
    if (dropbox) 'token_access_type': 'offline',
    if (!dropbox) 'response_mode': 'query',
  });

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
  stderr.writeln('Open this in a browser and sign in:\n\n$url\n');
  if (Platform.isMacOS) {
    await Process.run('open', [url.toString()]);
  }
  String? code;
  await for (final req in server) {
    final q = req.uri.queryParameters;
    if (req.uri.path != _path || q['state'] != state) {
      req.response.statusCode = 404;
      await req.response.close();
      continue;
    }
    req.response.write(q.containsKey('code')
        ? 'Signed in. You can close this tab.'
        : 'Sign-in failed: ${q['error'] ?? 'no code'}');
    await req.response.close();
    code = q['code'];
    if (code == null) stderr.writeln('provider answered ${q['error']}');
    break;
  }
  await server.close(force: true);
  if (code == null) {
    exitCode = 1;
    return;
  }
  final tokens = await exchangeAuthorizationCode(
    tokenEndpoint: endpoints.token,
    clientId: clientId,
    code: code,
    codeVerifier: pkce.verifier,
    redirectUri: _redirect,
    scopes: dropbox ? null : scopes,
  );
  final refresh = tokens.refreshToken;
  if (refresh == null) {
    stderr.writeln('no refresh token in the answer');
    exitCode = 1;
    return;
  }
  stdout.writeln(refresh);
}
