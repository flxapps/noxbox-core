import 'dart:async';
import 'dart:convert';
import 'dart:io' show TlsException;
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;

import 'object_store.dart';

/// Where a provider signs people in and hands out tokens.
class OAuthEndpoints {
  const OAuthEndpoints({required this.authorize, required this.token});

  final Uri authorize;
  final Uri token;

  /// Dropbox, for scoped apps.
  static final dropbox = OAuthEndpoints(
    authorize: Uri.parse('https://www.dropbox.com/oauth2/authorize'),
    token: Uri.parse('https://api.dropboxapi.com/oauth2/token'),
  );

  /// Microsoft identity platform, personal accounts only.
  static final microsoftConsumers = OAuthEndpoints(
    authorize: Uri.parse(
        'https://login.microsoftonline.com/consumers/oauth2/v2.0/authorize'),
    token: Uri.parse(
        'https://login.microsoftonline.com/consumers/oauth2/v2.0/token'),
  );
}

/// A PKCE verifier and its S256 challenge (RFC 7636). The verifier never
/// leaves this device until the code exchange.
class PkcePair {
  const PkcePair(this.verifier, this.challenge);

  /// 32 random bytes, which is a 43 character verifier.
  factory PkcePair.generate([Random? random]) {
    final r = random ?? Random.secure();
    final verifier = base64Url
        .encode(List<int>.generate(32, (_) => r.nextInt(256)))
        .replaceAll('=', '');
    return PkcePair(verifier, challengeOf(verifier));
  }

  final String verifier;
  final String challenge;

  static String challengeOf(String verifier) => base64Url
      .encode(crypto.sha256.convert(ascii.encode(verifier)).bytes)
      .replaceAll('=', '');

  @override
  String toString() => 'PkcePair(<redacted>)';
}

/// A random value for the `state` parameter.
String randomOAuthState([Random? random]) {
  final r = random ?? Random.secure();
  return base64Url
      .encode(List<int>.generate(24, (_) => r.nextInt(256)))
      .replaceAll('=', '');
}

/// What a token endpoint answered.
class OAuthTokens {
  const OAuthTokens({
    required this.accessToken,
    required this.expiresAt,
    this.refreshToken,
    this.accountId,
  });

  final String accessToken;
  final DateTime expiresAt;

  /// Present on a code exchange with offline access. Microsoft sends a new one
  /// on every refresh as well; Dropbox never does.
  final String? refreshToken;

  /// Dropbox's `account_id`, which tells two sign-ins of one account apart
  /// from two accounts. Null for Microsoft, whose token answer has none.
  final String? accountId;

  @override
  String toString() => 'OAuthTokens(<redacted>, expires $expiresAt)';
}

/// The token endpoint refused the grant. [code] is the OAuth error code
/// (`invalid_grant` when the refresh token was revoked or ran out, which only
/// a new sign-in mends). Never carries a token.
class OAuthRefused extends StoreAuthFailure {
  OAuthRefused(String code, {super.statusCode})
      : super('the provider refused the sign-in', code: code);
}

/// Trades an authorization code for tokens, as a public client: the verifier
/// stands in for a client secret.
Future<OAuthTokens> exchangeAuthorizationCode({
  required Uri tokenEndpoint,
  required String clientId,
  required String code,
  required String codeVerifier,
  required String redirectUri,
  List<String>? scopes,
  http.Client? client,
  DateTime Function()? now,
}) =>
    _tokenRequest(
      tokenEndpoint,
      {
        'grant_type': 'authorization_code',
        'client_id': clientId,
        'code': code,
        'code_verifier': codeVerifier,
        'redirect_uri': redirectUri,
        if (scopes != null) 'scope': scopes.join(' '),
      },
      client: client,
      now: now,
    );

Future<OAuthTokens> _tokenRequest(
  Uri endpoint,
  Map<String, String> form, {
  http.Client? client,
  DateTime Function()? now,
}) async {
  final c = client ?? http.Client();
  final started = (now ?? DateTime.now)();
  http.Response res;
  try {
    res = await c
        .post(endpoint,
            headers: const {'accept': 'application/json'}, body: form)
        .timeout(const Duration(seconds: 60));
  } on Exception catch (e) {
    if (e is TlsException) {
      throw StoreNetworkFailure('token request failed (TLS)', cause: e);
    }
    throw StoreNetworkFailure('token request failed (${e.runtimeType})',
        cause: e);
  } finally {
    if (client == null) c.close();
  }
  Object? json;
  try {
    json = jsonDecode(utf8.decode(res.bodyBytes));
  } on FormatException {
    json = null;
  }
  if (res.statusCode >= 500 || res.statusCode == 429) {
    throw StoreUnavailable('token endpoint unavailable',
        statusCode: res.statusCode);
  }
  if (res.statusCode != 200 || json is! Map) {
    final error = json is Map ? json['error'] : null;
    throw OAuthRefused(error is String ? error : 'token_error',
        statusCode: res.statusCode);
  }
  final access = json['access_token'];
  if (access is! String || access.isEmpty) {
    throw OAuthRefused('no_access_token', statusCode: res.statusCode);
  }
  final expiresIn = json['expires_in'];
  final seconds = expiresIn is int
      ? expiresIn
      : int.tryParse('${expiresIn ?? ''}') ?? 3600;
  final refresh = json['refresh_token'];
  final account = json['account_id'];
  return OAuthTokens(
    accessToken: access,
    expiresAt: started.add(Duration(seconds: seconds)),
    refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
    accountId: account is String ? account : null,
  );
}

/// Keeps an access token fresh from a refresh token, one refresh at a time
/// however many requests ask. A token is renewed five minutes before it runs
/// out, and at once when a provider refuses it.
class OAuthSession {
  OAuthSession({
    required this.tokenEndpoint,
    required this.clientId,
    required this._refreshToken,
    this.scopes,
    this.onRefreshToken,
    this._client,
    DateTime Function()? now,
    this._current,
  }) : _now = now ?? DateTime.now;

  final Uri tokenEndpoint;
  final String clientId;

  /// Sent with every refresh where the provider wants them (Microsoft).
  final List<String>? scopes;

  /// Hears a refresh token the provider swapped for the old one, which then
  /// is the one to keep.
  final void Function(String refreshToken)? onRefreshToken;
  final http.Client? _client;
  final DateTime Function() _now;

  String _refreshToken;
  OAuthTokens? _current;
  Future<OAuthTokens>? _inFlight;

  String get refreshToken => _refreshToken;

  static const _early = Duration(minutes: 5);

  /// A token that is good for a while, refreshed first when [refresh] or when
  /// it is about to run out.
  Future<String> accessToken({bool refresh = false}) async {
    final held = _current;
    if (!refresh &&
        held != null &&
        held.expiresAt.subtract(_early).isAfter(_now())) {
      return held.accessToken;
    }
    final tokens = await (_inFlight ??= _refresh().whenComplete(() {
      _inFlight = null;
    }));
    return tokens.accessToken;
  }

  Future<OAuthTokens> _refresh() async {
    final tokens = await _tokenRequest(
      tokenEndpoint,
      {
        'grant_type': 'refresh_token',
        'client_id': clientId,
        'refresh_token': _refreshToken,
        if (scopes != null) 'scope': scopes!.join(' '),
      },
      client: _client,
      now: _now,
    );
    _current = tokens;
    final next = tokens.refreshToken;
    if (next != null && next != _refreshToken) {
      _refreshToken = next;
      onRefreshToken?.call(next);
    }
    return tokens;
  }

  @override
  String toString() => 'OAuthSession($tokenEndpoint, <redacted>)';
}
