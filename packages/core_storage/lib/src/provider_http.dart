import 'dart:async';
import 'dart:io' show HttpDate, TlsException;
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'object_store.dart';

/// What a request carries. A body is either complete bytes, which a retry
/// sends again, or a stream opened anew for every attempt.
class ProviderRequest {
  ProviderRequest(
    this.method,
    this.url, {
    this.headers = const {},
    this.body,
    this.openBody,
    this.contentLength,
    this.authorized = true,
    this.followRedirects = false,
  });

  final String method;
  final Uri url;
  final Map<String, String> headers;
  final Uint8List? body;

  /// A body too large to hold, opened again for each attempt.
  final Stream<List<int>> Function()? openBody;
  final int? contentLength;

  /// Whether the bearer token goes along. Pre-signed URLs (OneDrive's upload
  /// and download URLs) refuse one.
  final bool authorized;
  final bool followRedirects;

  int get bodyLength => body?.length ?? contentLength ?? 0;
}

/// Gets a bearer token; with `refresh` a new one, because the last was refused.
typedef BearerToken = Future<String> Function({bool refresh});

/// Sends requests for the stores that speak plain HTTP to a provider's API
/// (WebDAV, Dropbox, OneDrive), with the retry rules S3ObjectStore follows:
/// network failures, 429 and 5xx are retried with exponential backoff and
/// jitter, honouring `Retry-After` up to [maxRetryWait]. A 401 makes it ask
/// [bearer] for a fresh token once and send again. Every other answer goes back
/// to the caller unread, to map onto the store's exceptions.
///
/// A body of 256 KiB or more, and every streamed one, has no time limit from
/// its size, as on S3: an attempt fails when no piece of it left for [timeout],
/// or no answer came for [BodyPace.tailFor] after the last one did. A body
/// read here fails when nothing arrives for [timeout]. A failed attempt is
/// closed before the next one starts.
class ProviderHttp {
  ProviderHttp({
    required this._client,
    this.bearer,
    this.basicAuth,
    this.timeout = const Duration(seconds: 60),
    this.maxAttempts = 4,
    this.maxRetryWait = const Duration(seconds: 60),
    this.isExpiredToken,
    this.onSuccess,
    Random? random,
  }) : _random = random ?? Random();

  /// Hears the headers of every 2xx answer, for the server's clock.
  final void Function(Map<String, String> headers)? onSuccess;

  final http.Client _client;
  final BearerToken? bearer;

  /// The `Authorization` value for Basic auth, when the store uses it.
  final String? basicAuth;
  final Duration timeout;
  final int maxAttempts;

  /// A `Retry-After` longer than this ends the retries; the caller's own
  /// schedule tries again later.
  final Duration maxRetryWait;

  /// Whether a 401 says the token ran out, so a refreshed one may work. All
  /// 401s count when null.
  final bool Function(int status, Uint8List body)? isExpiredToken;
  final Random _random;

  /// Smaller bodies extend [timeout] by one second per this many bytes.
  static const _uploadBytesPerSecond = 64 * 1024;

  /// From this size on, and for every [ProviderRequest.openBody], a body goes
  /// out in pieces whose pace is watched ([BodyPace]).
  static const _pacedFrom = 256 * 1024;

  /// Sends [request] and reads the whole body. Returns any status the retry
  /// rules do not consume.
  Future<http.Response> send(
    ProviderRequest request, {
    AbortSignal? abort,
    void Function(int bytes)? onSent,
    void Function(int attempt)? onAttempt,
  }) async {
    final streamed = await sendStreamed(
      request,
      abort: abort,
      onSent: onSent,
      onAttempt: onAttempt,
      buffer: true,
    );
    return http.Response.bytes(
      streamed.$2!,
      streamed.$1.statusCode,
      headers: streamed.$1.headers,
      request: streamed.$1.request,
    );
  }

  /// [send] that leaves a successful body unread when [buffer] is false.
  Future<(http.StreamedResponse, Uint8List?)> sendStreamed(
    ProviderRequest request, {
    AbortSignal? abort,
    void Function(int bytes)? onSent,
    void Function(int attempt)? onAttempt,
    bool buffer = false,
  }) async {
    var refreshed = false;
    final length = request.bodyLength;
    final paced = request.openBody != null || length >= _pacedFrom;
    final wait = timeout + Duration(seconds: length ~/ _uploadBytesPerSecond);
    final tail = BodyPace.tailFor(length, timeout);
    for (var attempt = 1;; attempt++) {
      if (abort != null && abort.aborted) throw const WriteAborted();
      onAttempt?.call(attempt);
      final trigger = Completer<void>();
      void pull() {
        if (!trigger.isCompleted) trigger.complete();
      }

      final stopListening = abort?.listen(pull);
      final pace = paced ? BodyPace(length, onSent) : null;
      http.StreamedResponse res;
      Uint8List? bytes;
      try {
        final req = await _build(request, trigger.future, pace, onSent);
        final sent = _client.send(req);
        res = pace == null
            ? await sent.timeout(wait)
            : await pace.watch(sent, idle: timeout, tail: tail, stall: pull);
        if (buffer || !_ok(res.statusCode)) {
          bytes = await http.ByteStream(res.stream.timeout(timeout)).toBytes();
        }
      } on Object catch (e) {
        stopListening?.call();
        // What is left of the attempt closes: a body still going out or an
        // answer still coming in would share the line with the next attempt.
        pull();
        if (e is StoreException || e is! Exception) rethrow;
        if (abort != null && abort.aborted) throw const WriteAborted();
        if (e is! TlsException && attempt < maxAttempts) {
          await _backoff(attempt, null, abort);
          continue;
        }
        throw StoreNetworkFailure('request failed (${e.runtimeType})',
            cause: e);
      }
      stopListening?.call();
      final status = res.statusCode;
      if (status == 401 &&
          bearer != null &&
          request.authorized &&
          !refreshed &&
          (isExpiredToken?.call(status, bytes ?? Uint8List(0)) ?? true)) {
        refreshed = true;
        await bearer!(refresh: true);
        continue;
      }
      if (_retryable(status) && attempt < maxAttempts) {
        final after = retryAfter(res.headers['retry-after']);
        if (after == null || after <= maxRetryWait) {
          await _backoff(attempt, after, abort);
          continue;
        }
      }
      if (_ok(status)) onSuccess?.call(res.headers);
      return (res, bytes);
    }
  }

  static bool _ok(int status) => status >= 200 && status < 300;

  static bool _retryable(int status) =>
      status == 429 || status == 500 || status == 502 || status == 503 ||
      status == 504;

  /// A paced request when [pace] is given, its body read in pieces as the
  /// connection takes them; otherwise one whose body is sent whole.
  Future<http.BaseRequest> _build(
    ProviderRequest r,
    Future<void> abortTrigger,
    BodyPace? pace,
    void Function(int bytes)? onSent,
  ) async {
    final headers = <String, String>{...r.headers};
    if (r.authorized) {
      final token = bearer;
      if (token != null) {
        headers['authorization'] = 'Bearer ${await token(refresh: false)}';
      } else if (basicAuth != null) {
        headers['authorization'] = basicAuth!;
      }
    }
    final body = r.body;
    if (pace != null) {
      final open = r.openBody;
      return _StreamingRequest(
        r.method,
        r.url,
        open ?? () => Stream.value(body ?? Uint8List(0)),
        pace,
        abortTrigger,
      )
        ..followRedirects = r.followRedirects
        ..contentLength = open != null ? r.contentLength : body?.length
        ..headers.addAll(headers);
    }
    final req = http.AbortableRequest(r.method, r.url,
        abortTrigger: abortTrigger)
      ..followRedirects = r.followRedirects
      ..headers.addAll(headers);
    if (body != null) {
      req.bodyBytes = body;
      onSent?.call(body.length);
    }
    return req;
  }

  Future<void> _backoff(int attempt, Duration? after, AbortSignal? abort) {
    final Duration delay;
    if (after != null) {
      delay = after + Duration(milliseconds: _random.nextInt(250));
    } else {
      final base = min(300 * pow(2, attempt - 1).toInt(), 8000);
      delay = Duration(milliseconds: base + _random.nextInt(base + 1));
    }
    final wait = Future<void>.delayed(delay);
    if (abort == null) return wait;
    final aborted = Completer<void>();
    final stop = abort.listen(aborted.complete);
    return Future.any([wait, aborted.future]).whenComplete(stop);
  }

  /// A `Retry-After` in seconds or as an HTTP date.
  static Duration? retryAfter(String? value) {
    if (value == null) return null;
    final v = value.trim();
    final seconds = int.tryParse(v);
    if (seconds != null) return Duration(seconds: max(0, seconds));
    try {
      final at = HttpDate.parse(v);
      final d = at.difference(DateTime.now());
      return d.isNegative ? Duration.zero : d;
    } on Exception {
      return null;
    }
  }
}

/// An HTTP date in any of the three forms servers send, or null.
DateTime? parseHttpDateOrNull(String? value) {
  if (value == null) return null;
  try {
    return HttpDate.parse(value.trim()).toUtc();
  } on Exception {
    return DateTime.tryParse(value.trim())?.toUtc();
  }
}

/// The provider's clock as the `Date` header of its last successful answer
/// shows it, for the stores' [ServerClock].
class ServerTimeTracker {
  ServerTimeTracker([DateTime Function()? now]) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  int? offsetMs;

  void observe(Map<String, String> headers) {
    final value = headers['date'];
    if (value == null) return;
    final DateTime at;
    try {
      at = HttpDate.parse(value);
    } on Exception {
      return;
    }
    offsetMs = at.millisecondsSinceEpoch - _now().millisecondsSinceEpoch;
  }
}

/// [body] of an answer whose headers arrived, as a store hands it out: an
/// error of the connection becomes a [StoreNetworkFailure], and so does a body
/// that sends nothing for [idle] while it is read. Time the reader spends
/// paused does not count. A stalled body is cancelled, which closes its
/// connection.
Stream<List<int>> answerBody(Stream<List<int>> body, Duration idle) => body
    .timeout(idle, onTimeout: (sink) {
      sink
        ..addError(StoreNetworkFailure('body stalled'))
        ..close();
    })
    .handleError(
      (Object e) => throw StoreNetworkFailure(
          'body read failed (${e.runtimeType})',
          cause: e),
      test: (e) => e is Exception && e is! StoreException,
    );

/// How far a paced body has gone out, and since when nothing has.
class BodyPace {
  BodyPace(this.total, this.onSent);

  /// What a socket's send buffer can still hold after the last piece left this
  /// process, and the slowest line the wait for the answer allows for.
  static const _socketBuffer = 4 * 1024 * 1024;
  static const _tailBytesPerSecond = 16 * 1024;
  static const _look = Duration(seconds: 2);

  /// How long the answer to a body of [length] bytes may take after its last
  /// piece left: [wait], and the bytes still in the socket's buffer at a slow
  /// line's pace.
  static Duration tailFor(int length, Duration wait) =>
      wait +
      Duration(seconds: min(length, _socketBuffer) ~/ _tailBytesPerSecond);

  final int total;
  final void Function(int bytes)? onSent;
  final Stopwatch _quiet = Stopwatch()..start();
  int _taken = 0;

  bool get allTaken => _taken >= total;

  void took(int bytes) {
    _taken += bytes;
    _quiet
      ..reset()
      ..start();
    onSent?.call(bytes);
  }

  /// No byte taken for [idle] while the body goes out, or no answer for [tail]
  /// after the last one was.
  bool overdue({required Duration idle, required Duration tail}) =>
      _quiet.elapsed > (allTaken ? tail : idle);

  /// [response], or a [TimeoutException] once [overdue]. [stall] runs first,
  /// to close the attempt. The quiet time counts from here, since the body
  /// only starts to go out once the request was handed to the client: a
  /// token fetched while it was built is not a silent line.
  Future<T> watch<T>(
    Future<T> response, {
    required Duration idle,
    required Duration tail,
    required void Function() stall,
  }) async {
    _quiet
      ..reset()
      ..start();
    final stalled = Completer<T>();
    final timer = Timer.periodic(_look, (t) {
      if (!overdue(idle: idle, tail: tail)) return;
      t.cancel();
      stall();
      if (!stalled.isCompleted) {
        stalled.completeError(TimeoutException('no bytes went out', idle));
      }
    });
    try {
      return await Future.any([response, stalled.future]);
    } finally {
      timer.cancel();
    }
  }
}

/// A request whose body is read from a stream as the connection takes it, in
/// pieces that [BodyPace] counts.
class _StreamingRequest extends http.BaseRequest with http.Abortable {
  _StreamingRequest(
    super.method,
    super.url,
    this._open,
    this._pace,
    this.abortTrigger,
  );

  static const _piece = 64 * 1024;

  final Stream<List<int>> Function() _open;
  final BodyPace _pace;

  @override
  final Future<void>? abortTrigger;

  @override
  http.ByteStream finalize() {
    super.finalize();
    final pace = _pace;
    final expected = contentLength;
    Stream<List<int>> counted() async* {
      var sent = 0;
      await for (final chunk in _open()) {
        sent += chunk.length;
        if (expected != null && sent > expected) {
          throw StoreException('body longer than announced');
        }
        for (var at = 0; at < chunk.length; at += _piece) {
          final end = min(at + _piece, chunk.length);
          // Counted when the connection asks for the next one: a paused
          // listener holds this generator at the yield.
          yield chunk is Uint8List
              ? Uint8List.sublistView(chunk, at, end)
              : chunk.sublist(at, end);
          pace.took(end - at);
        }
      }
      if (expected != null && sent != expected) {
        throw StoreException('body shorter than announced');
      }
    }

    return http.ByteStream(counted());
  }
}

/// Reads exactly [length] bytes from [source] into a buffer, or fewer at its
/// end. For cutting a stream into fragments of a fixed size.
class ChunkReader {
  ChunkReader(Stream<List<int>> source) : _it = StreamIterator(source);

  final StreamIterator<List<int>> _it;
  List<int>? _rest;
  int _restAt = 0;
  bool _done = false;

  Future<Uint8List> read(int length) async {
    final out = BytesBuilder(copy: false);
    var need = length;
    while (need > 0) {
      var rest = _rest;
      if (rest == null || _restAt >= rest.length) {
        if (_done || !await _it.moveNext()) {
          _done = true;
          break;
        }
        rest = _rest = _it.current;
        _restAt = 0;
      }
      final take = min(need, rest.length - _restAt);
      out.add(Uint8List.fromList(rest.sublist(_restAt, _restAt + take)));
      _restAt += take;
      need -= take;
    }
    return out.takeBytes();
  }

  /// Whether the source has at least one more byte.
  Future<bool> hasMore() async {
    final rest = _rest;
    if (rest != null && _restAt < rest.length) return true;
    if (_done) return false;
    while (await _it.moveNext()) {
      if (_it.current.isEmpty) continue;
      _rest = _it.current;
      _restAt = 0;
      return true;
    }
    _done = true;
    return false;
  }

  Future<void> cancel() => _it.cancel();
}
