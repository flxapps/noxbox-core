import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// One request as the fake saw it.
class Seen {
  Seen(this.method, this.url, this.headers, this.body);

  final String method;
  final Uri url;
  final Map<String, String> headers;
  final Uint8List body;

  Map<String, dynamic> get json =>
      jsonDecode(utf8.decode(body)) as Map<String, dynamic>;

  /// Dropbox's `Dropbox-API-Arg` header.
  Map<String, dynamic> get arg =>
      jsonDecode(headers['dropbox-api-arg']!) as Map<String, dynamic>;

  Map<String, String> get form => Uri.splitQueryString(utf8.decode(body));
}

/// A recorded answer: status, body and headers.
class Answer {
  Answer(this.status, Object? body, {this.headers = const {}})
      : bytes = body is List<int>
            ? Uint8List.fromList(body)
            : body is String
                ? Uint8List.fromList(utf8.encode(body))
                : body == null
                    ? Uint8List(0)
                    : Uint8List.fromList(utf8.encode(jsonEncode(body)));

  final int status;
  final Uint8List bytes;
  final Map<String, String> headers;
}

/// Serves frozen answers by route. A route is `METHOD url` where the url is
/// matched up to the query (`*` at its end matches any rest). Answers of one
/// route are taken in order; the last one repeats.
class RecordedHttp {
  final _routes = <String, List<Answer>>{};
  final seen = <Seen>[];

  void on(String route, List<Answer> answers) => _routes[route] = [...answers];

  List<Seen> to(String route) => [
        for (final s in seen)
          if (_matches(route, s)) s,
      ];

  bool _matches(String route, Seen s) {
    final space = route.indexOf(' ');
    final method = route.substring(0, space);
    final url = route.substring(space + 1);
    if (method != s.method) return false;
    final full = s.url.replace(query: '').toString().replaceAll(RegExp(r'\?$'), '');
    if (url.endsWith('*')) {
      return s.url.toString().startsWith(url.substring(0, url.length - 1));
    }
    return full == url;
  }

  http.Client get client => MockClient((req) async {
        final s = Seen(req.method, req.url, req.headers, req.bodyBytes);
        seen.add(s);
        for (final e in _routes.entries) {
          if (!_matches(e.key, s)) continue;
          final list = e.value;
          final a = list.length > 1 ? list.removeAt(0) : list.first;
          return http.Response.bytes(a.bytes, a.status, headers: {
            if (a.bytes.isNotEmpty && !a.headers.containsKey('content-type'))
              'content-type': 'application/json',
            ...a.headers,
          });
        }
        return http.Response('no recorded answer for ${req.method} ${req.url}',
            599);
      });
}
