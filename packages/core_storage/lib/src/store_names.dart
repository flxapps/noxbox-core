import 'dart:convert';

import 'object_store.dart';

/// Maps object keys onto folder and file names that Dropbox, OneDrive and
/// WebDAV servers store unchanged and give back unchanged.
///
/// Those providers fold case (`A` and `a` are one file on Dropbox, OneDrive
/// and a Mac's disk), may normalise Unicode, and refuse characters or names
/// that Windows refuses. A name here holds only `a-z`, `0-9`, `-`, `_`, `.`
/// and `~`; every other character is written as `=` and the two lower-case hex
/// digits of each of its UTF-8 bytes, `=` itself included. The keys Noxbox
/// writes (UUIDs, lower-case hex, digits, `~`, `_`) pass through untouched.
///
/// A name that is not the encoding of some segment, such as a file someone
/// put into the folder by hand, decodes to null and is left out of listings.
abstract final class StoreNames {
  /// Longest name the providers take; Dropbox and OneDrive stop at 255.
  static const maxNameLength = 255;

  /// Windows device names, which stay reserved with any extension.
  static const _devices = {
    'con', 'prn', 'aux', 'nul', //
    'com0', 'com1', 'com2', 'com3', 'com4', 'com5', 'com6', 'com7', 'com8',
    'com9', 'lpt0', 'lpt1', 'lpt2', 'lpt3', 'lpt4', 'lpt5', 'lpt6', 'lpt7',
    'lpt8', 'lpt9',
  };

  /// Names OneDrive refuses or sync clients skip.
  static const _skipped = {'desktop.ini', 'thumbs.db', '.lock', '.ds_store'};

  static final _hexPair = RegExp(r'^[0-9a-f]{2}$');

  static bool _plain(int c) =>
      (c >= 0x61 && c <= 0x7a) || // a-z
      (c >= 0x30 && c <= 0x39) || // 0-9
      c == 0x2d || // -
      c == 0x5f || // _
      c == 0x2e || // .
      c == 0x7e; // ~

  static String _hex(int byte) => '=${byte.toRadixString(16).padLeft(2, '0')}';

  /// The name for one key segment. An empty segment becomes a lone `=`.
  static String encodeSegment(String segment) {
    if (segment.isEmpty) return '=';
    final out = StringBuffer();
    final runes = segment.runes.toList();
    for (var i = 0; i < runes.length; i++) {
      final r = runes[i];
      if (r < 0x80 && _plain(r)) {
        out.writeCharCode(r);
      } else {
        for (final b in utf8.encode(String.fromCharCode(r))) {
          out.write(_hex(b));
        }
      }
    }
    var name = out.toString();
    // Windows, and with it OneDrive and Dropbox's clients, drop a trailing dot.
    if (name.endsWith('.')) {
      name = '${name.substring(0, name.length - 1)}${_hex(0x2e)}';
    }
    // SharePoint, which OneDrive runs on, refuses `_vti_` anywhere in a name.
    name = name.replaceAll('_vti_', '${_hex(0x5f)}vti_');
    if (_devices.contains(name.split('.').first) || _skipped.contains(name)) {
      name = '${_hex(name.codeUnitAt(0))}${name.substring(1)}';
    }
    return name;
  }

  /// The segment [name] encodes, or null when [name] is not an encoding this
  /// class would have produced.
  static String? decodeSegment(String name) {
    if (name == '=') return '';
    if (name.isEmpty) return null;
    final bytes = <int>[];
    for (var i = 0; i < name.length; i++) {
      final c = name.codeUnitAt(i);
      if (c == 0x3d) {
        if (i + 3 > name.length) return null;
        final digits = name.substring(i + 1, i + 3);
        if (!_hexPair.hasMatch(digits)) return null;
        final v = int.parse(digits, radix: 16);
        bytes.add(v);
        i += 2;
      } else if (c < 0x80 && _plain(c)) {
        bytes.add(c);
      } else {
        return null;
      }
    }
    final String segment;
    try {
      segment = utf8.decode(bytes);
    } on FormatException {
      return null;
    }
    return encodeSegment(segment) == name ? segment : null;
  }

  /// The provider path for [key], segments joined with `/`. Throws a
  /// [StoreException] with code `InvalidKey` for a key no provider can hold.
  static String encodeKey(String key) {
    checkObjectKey(key);
    final names = key.split('/').map(encodeSegment).toList();
    for (final n in names) {
      if (n.length > maxNameLength) {
        throw StoreException('object key segment too long for this store',
            code: 'InvalidKey', key: key);
      }
    }
    return names.join('/');
  }

  /// The key for a provider path relative to the store's root, or null when
  /// any part of it is not one of ours.
  static String? decodePath(String path) {
    final out = <String>[];
    for (final name in path.split('/')) {
      final s = decodeSegment(name);
      if (s == null) return null;
      out.add(s);
    }
    return out.join('/');
  }
}
