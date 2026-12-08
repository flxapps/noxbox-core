import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart' show Keys;
import 'package:sodium/sodium.dart';

import 'link_format.dart' show isLinkName;

// What a visitor's upload to a link holds, byte for byte:
//
//   "OBCI" | 0x01 | crypto_box_seal(fileKey, pk), 80 bytes
//   | crypto_secretstream_xchacha20poly1305 header, 24 bytes, under fileKey
//   | the metadata message | the file in messages of 1 MiB, the last FINAL
//
// The metadata message's plaintext is UTF-8 JSON `{v, name, size, mime,
// lastModified, from, id}` padded with spaces to exactly [kContribMetaBytes], so
// a reader knows where it ends without a length in the clear. `id` is 32 hex
// characters the page made for this upload, so it can tell later that the file
// was added; pages from before it leave it out, and it stays version 1 because
// an older app build deletes what has a version it does not know. Everything in
// it came from whoever held the link, and is read as such.

const List<int> kContribMagic = [0x4F, 0x42, 0x43, 0x49];
const int kContribVersion = 1;

/// `crypto_box_seal` of a 32-byte key: the key plus 48 bytes.
const int kContribSealedKeyBytes = 80;
const int kContribStreamHeaderBytes = 24;
const int kContribHeaderBytes =
    4 + 1 + kContribSealedKeyBytes + kContribStreamHeaderBytes;
const int kContribMetaBytes = 4096;
const int kContribChunkBytes = 1024 * 1024;

/// `crypto_secretstream_xchacha20poly1305_ABYTES`.
const int kContribTagBytes = 17;

/// The smallest object that can hold a file of one byte.
const int kContribMinBytes =
    kContribHeaderBytes + kContribMetaBytes + 2 * kContribTagBytes + 1;

/// The longest name of a sender that is kept, in characters.
const int kContribMaxFrom = 60;

const int _maxRawName = 1024;
const int _maxMime = 127;

/// Why an upload is not taken. Logged by this name alone.
enum ContribFault {
  /// Ends before a part it needs.
  truncated,

  /// Does not start with `OBCI`.
  magic,

  /// A format version this build does not read.
  version,

  /// The sealed key does not open with the link's key pair.
  key,

  /// The metadata is not one JSON object of the right size.
  meta,

  /// A field of the metadata is missing or holds what it may not.
  field,

  /// A message does not authenticate, or one follows the final one.
  stream,

  /// The file is not as long as the metadata says.
  size,

  /// More than the link takes.
  tooLarge,

  /// The bytes are not a photo or a video.
  notMedia,
}

class ContribRefused implements Exception {
  const ContribRefused(this.fault);

  final ContribFault fault;

  @override
  String toString() => 'ContribRefused(${fault.name})';
}

/// The part before the messages.
class ContribHeader {
  const ContribHeader._(this.sealedKey, this.streamHeader);

  /// Reads the first [kContribHeaderBytes] of [bytes].
  factory ContribHeader.parse(Uint8List bytes) {
    if (bytes.length < kContribHeaderBytes) {
      throw const ContribRefused(ContribFault.truncated);
    }
    for (var i = 0; i < kContribMagic.length; i++) {
      if (bytes[i] != kContribMagic[i]) {
        throw const ContribRefused(ContribFault.magic);
      }
    }
    if (bytes[4] != kContribVersion) {
      throw const ContribRefused(ContribFault.version);
    }
    const keyAt = 5;
    const headerAt = keyAt + kContribSealedKeyBytes;
    return ContribHeader._(
      Uint8List.fromList(bytes.sublist(keyAt, headerAt)),
      Uint8List.fromList(
        bytes.sublist(headerAt, headerAt + kContribStreamHeaderBytes),
      ),
    );
  }

  final Uint8List sealedKey;
  final Uint8List streamHeader;
}

/// What the visitor's page said about the file. Nothing here is trusted: the
/// name is not yet safe to create, the type is checked against the bytes, and
/// the date only counts when it is plausible.
class ContribMeta {
  const ContribMeta({
    required this.name,
    required this.size,
    required this.from,
    this.mime,
    this.lastModifiedMs,
    this.uploadId,
  });

  /// The metadata message's plaintext. Throws [ContribRefused].
  factory ContribMeta.parse(Uint8List plain, {required int maxBytes}) {
    if (plain.length > kContribMetaBytes) {
      throw const ContribRefused(ContribFault.meta);
    }
    final Object? doc;
    try {
      doc = jsonDecode(utf8.decode(plain));
    } on FormatException {
      throw const ContribRefused(ContribFault.meta);
    }
    if (doc is! Map<String, dynamic>) {
      throw const ContribRefused(ContribFault.meta);
    }
    if (doc['v'] != 1) throw const ContribRefused(ContribFault.version);
    final name = doc['name'];
    final size = doc['size'];
    // An empty name is a file the browser had no name for; it gets one.
    if (name is! String || name.length > _maxRawName) {
      throw const ContribRefused(ContribFault.field);
    }
    if (size is! int || size < 1) {
      throw const ContribRefused(ContribFault.field);
    }
    if (size > maxBytes) throw const ContribRefused(ContribFault.tooLarge);
    final from = doc['from'];
    if (from != null && from is! String) {
      throw const ContribRefused(ContribFault.field);
    }
    final mime = doc['mime'];
    final modified = doc['lastModified'];
    final id = doc['id'];
    return ContribMeta(
      name: name,
      size: size,
      from: cleanContribFrom(from as String? ?? ''),
      mime:
          mime is String && _mimeShape.hasMatch(mime) && mime.length <= _maxMime
          ? mime.toLowerCase()
          : null,
      lastModifiedMs: modified is num && modified.isFinite
          ? modified.toInt()
          : null,
      // Anything but 32 lowercase hex is no id: the file still counts, the page
      // just cannot tell it was added.
      uploadId: id is String && isLinkName(id) ? id : null,
    );
  }

  static final RegExp _mimeShape = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9!#$&^_.+-]*/[A-Za-z0-9][A-Za-z0-9!#$&^_.+-]*$',
  );

  /// As the visitor's file had it, raw. [contribSafeName] makes it a file name.
  final String name;
  final int size;

  /// Cleaned, possibly empty.
  final String from;
  final String? mime;
  final int? lastModifiedMs;

  /// The id the visitor's page gave this upload, null without a valid one.
  final String? uploadId;
}

/// [ms] when it could be a file's date: after 1990 and no later than a day past
/// [nowMs]. A browser takes the date from the visitor's disk, which may be
/// anything.
int? plausibleContribDate(int? ms, int nowMs) {
  if (ms == null) return null;
  const earliest = 631152000000; // 1990-01-01
  if (ms < earliest || ms > nowMs + const Duration(days: 1).inMilliseconds) {
    return null;
  }
  return ms;
}

/// How much one link may add without asking within [kContribAutoWindow]. What
/// arrives beyond it waits for a look like any upload to a link that asks.
const int kContribAutoFiles = 200;
const int kContribAutoBytes = 2000000000;
const Duration kContribAutoWindow = Duration(hours: 24);

/// One batch a link added without asking: when, how many files, how many bytes.
typedef ContribAutoEntry = ({int ms, int files, int bytes});

/// [history] without what lies [kContribAutoWindow] or more before [nowMs].
List<ContribAutoEntry> contribAutoRecent(
  Iterable<ContribAutoEntry> history,
  int nowMs,
) {
  final from = nowMs - kContribAutoWindow.inMilliseconds;
  return [
    for (final e in history)
      if (e.ms > from && e.ms <= nowMs) e,
  ];
}

/// How many of [sizes], taken in order, a link may still add without asking:
/// at most [kContribAutoFiles] files and [kContribAutoBytes] bytes within the
/// window before [nowMs], counting [history]. Stops at the first that does not
/// fit, so nothing that arrived later goes in ahead of what has to wait. An
/// entry from the future, by a clock that was set back, counts as nothing.
int contribAutoRoom(
  Iterable<ContribAutoEntry> history,
  List<int> sizes,
  int nowMs,
) {
  var files = 0;
  var bytes = 0;
  for (final e in contribAutoRecent(history, nowMs)) {
    files += e.files;
    bytes += e.bytes;
  }
  var fits = 0;
  for (final size in sizes) {
    if (files + 1 > kContribAutoFiles || bytes + size > kContribAutoBytes) {
      break;
    }
    files++;
    bytes += size;
    fits++;
  }
  return fits;
}

/// Opens contributions with a link's key pair.
class ContribOpener {
  ContribOpener(this.sodium);

  final Sodium sodium;

  /// Reads [cipher], the whole object, and hands the file to [write] chunk by
  /// chunk, after [onMeta] has seen what it is. Throws [ContribRefused] for
  /// anything that is not a whole contribution sealed to [publicKey] of at most
  /// [maxBytes]; what [write] got by then is to be thrown away.
  Future<ContribMeta> open(
    Stream<List<int>> cipher, {
    required Uint8List publicKey,
    required Uint8List secretKey,
    required int maxBytes,
    required Future<void> Function(Uint8List chunk) write,
    FutureOr<void> Function(ContribMeta meta)? onMeta,
  }) async {
    final secretStream = sodium.crypto.secretStream;
    if (secretStream.headerBytes != kContribStreamHeaderBytes ||
        secretStream.aBytes != kContribTagBytes) {
      throw StateError('secretstream layout mismatch');
    }
    var head = Uint8List(kContribHeaderBytes);
    var headFilled = 0;
    var total = 0;

    StreamController<SecretStreamCipherMessage>? frames;
    StreamSubscription<SecretStreamPlainMessage>? pulling;
    final ready = <SecretStreamPlainMessage>[];
    Object? failure;
    var frame = Uint8List(kContribMetaBytes + kContribTagBytes);
    var filled = 0;
    ContribMeta? meta;
    var written = 0;
    var finalSeen = false;
    SecureKey? fileKey;

    void check() {
      if (failure != null) throw const ContribRefused(ContribFault.stream);
    }

    Future<void> takeReady() async {
      final now = List.of(ready);
      ready.clear();
      for (final message in now) {
        if (meta == null) {
          if (message.tag == SecretStreamMessageTag.finalPush) {
            throw const ContribRefused(ContribFault.size);
          }
          if (message.message.length != kContribMetaBytes) {
            throw const ContribRefused(ContribFault.meta);
          }
          meta = ContribMeta.parse(message.message, maxBytes: maxBytes);
          await onMeta?.call(meta!);
          continue;
        }
        written += message.message.length;
        if (written > meta!.size) throw const ContribRefused(ContribFault.size);
        if (message.tag == SecretStreamMessageTag.finalPush) finalSeen = true;
        if (message.message.isNotEmpty) await write(message.message);
      }
    }

    void push(Uint8List bytes) {
      frames!.add(SecretStreamCipherMessage(bytes));
      check();
    }

    void start(ContribHeader header) {
      final Uint8List opened;
      final sk = Keys.fromBytes(sodium, secretKey);
      try {
        opened = sodium.crypto.box.sealOpen(
          cipherText: header.sealedKey,
          publicKey: publicKey,
          secretKey: sk,
        );
      } on SodiumException {
        throw const ContribRefused(ContribFault.key);
      } finally {
        sk.dispose();
      }
      if (opened.length != Keys.keyBytes) {
        throw const ContribRefused(ContribFault.key);
      }
      fileKey = Keys.fromBytes(sodium, opened);
      opened.fillRange(0, opened.length, 0);
      // A synchronous controller, so a frame is decrypted before `add` returns.
      frames = StreamController<SecretStreamCipherMessage>(sync: true);
      pulling = secretStream
          .pullEx(cipherStream: frames!.stream, key: fileKey!)
          .listen(
            ready.add,
            onError: (Object e) => failure ??= e,
            cancelOnError: false,
          );
      push(header.streamHeader);
    }

    try {
      await for (final bytes in cipher) {
        total += bytes.length;
        if (total > maxBytes) throw const ContribRefused(ContribFault.tooLarge);
        var offset = 0;
        while (offset < bytes.length) {
          if (headFilled < kContribHeaderBytes) {
            final take = min(
              kContribHeaderBytes - headFilled,
              bytes.length - offset,
            );
            head.setRange(headFilled, headFilled + take, bytes, offset);
            headFilled += take;
            offset += take;
            if (headFilled == kContribHeaderBytes) {
              start(ContribHeader.parse(head));
              head = Uint8List(0);
            }
            continue;
          }
          if (finalSeen) throw const ContribRefused(ContribFault.stream);
          final take = min(frame.length - filled, bytes.length - offset);
          frame.setRange(filled, filled + take, bytes, offset);
          filled += take;
          offset += take;
          if (filled == frame.length) {
            push(frame);
            await takeReady();
            frame = Uint8List(kContribChunkBytes + kContribTagBytes);
            filled = 0;
          }
        }
      }
      if (headFilled < kContribHeaderBytes || meta == null && filled == 0) {
        throw const ContribRefused(ContribFault.truncated);
      }
      if (filled > 0) {
        if (finalSeen) throw const ContribRefused(ContribFault.stream);
        if (filled < kContribTagBytes) {
          throw const ContribRefused(ContribFault.truncated);
        }
        push(Uint8List.sublistView(frame, 0, filled));
        await takeReady();
      }
      if (meta == null || !finalSeen) {
        throw const ContribRefused(ContribFault.truncated);
      }
      if (written != meta!.size) throw const ContribRefused(ContribFault.size);
      return meta!;
    } finally {
      await pulling?.cancel();
      final f = frames;
      if (f != null && !f.isClosed) await f.close();
      fileKey?.dispose();
    }
  }
}

/// A file name that is safe to create in a directory of its own, by the rules
/// the Android share target uses for what another app sends: the base name
/// only, no control, format or private-use characters, `:*?"<>|` replaced, no
/// leading or trailing dots, at most 200 UTF-8 bytes with the extension kept.
/// [extension] is added when the name has none.
String contribSafeName(String? raw, {String? extension}) {
  const maxBytes = 200;
  const fallback = 'photo';
  final base = (raw ?? '').replaceAll(r'\', '/').split('/').last;
  final visible = StringBuffer();
  for (final cp in base.runes) {
    if (_invisible(cp)) continue;
    visible.write(
      cp < 0x80 && ':*?"<>|'.contains(String.fromCharCode(cp))
          ? '_'
          : String.fromCharCode(cp),
    );
  }
  var name = _trimDotsAndSpace(visible.toString());
  if (name.isEmpty) name = fallback;
  final own = _extensionOf(name);
  final ext =
      own ?? (extension != null && _isExtension(extension) ? extension : null);
  final stem = own != null ? name.substring(0, name.lastIndexOf('.')) : name;
  if (ext == null) return _capBytes(stem, maxBytes, fallback);
  return '${_capBytes(stem, maxBytes - utf8.encode(ext).length - 1, fallback)}.$ext';
}

/// What a visitor typed as their name, as one line of plain text.
String cleanContribFrom(String raw) {
  final out = StringBuffer();
  var space = false;
  for (final cp in raw.runes) {
    if (_invisible(cp)) {
      // A line break becomes a space, the rest goes.
      if (cp == 0x0A ||
          cp == 0x0D ||
          cp == 0x09 ||
          cp == 0x2028 ||
          cp == 0x2029) {
        space = out.isNotEmpty;
      }
      continue;
    }
    final ch = String.fromCharCode(cp);
    if (ch.trim().isEmpty) {
      space = out.isNotEmpty;
      continue;
    }
    if (space) out.write(' ');
    space = false;
    out.write(ch);
  }
  final runes = out.toString().runes.toList();
  return String.fromCharCodes(
    runes.length > kContribMaxFrom ? runes.sublist(0, kContribMaxFrom) : runes,
  ).trim();
}

bool _invisible(int cp) {
  if (cp < 0x20 || (cp >= 0x7F && cp < 0xA0)) return true;
  if (cp >= 0xD800 && cp <= 0xDFFF) return true;
  if (cp >= 0xE000 && cp <= 0xF8FF) return true;
  if (cp >= 0xF0000) return true;
  if (cp >= 0xFDD0 && cp <= 0xFDEF) return true;
  if (cp & 0xFFFE == 0xFFFE) return true;
  const format = [
    (0x00AD, 0x00AD),
    (0x0600, 0x0605),
    (0x061C, 0x061C),
    (0x06DD, 0x06DD),
    (0x070F, 0x070F),
    (0x08E2, 0x08E2),
    (0x180E, 0x180E),
    (0x200B, 0x200F),
    (0x2028, 0x202E),
    (0x2060, 0x206F),
    (0xFEFF, 0xFEFF),
    (0xFFF9, 0xFFFB),
    (0x110BD, 0x110BD),
    (0x110CD, 0x110CD),
    (0x13430, 0x1343F),
    (0x1BCA0, 0x1BCA3),
    (0x1D173, 0x1D17A),
    (0xE0001, 0xE007F),
  ];
  for (final (from, to) in format) {
    if (cp >= from && cp <= to) return true;
  }
  return false;
}

String _trimDotsAndSpace(String text) {
  var start = 0;
  var end = text.length;
  bool trimmable(String ch) => ch == '.' || ch.trim().isEmpty;
  while (start < end && trimmable(text[start])) {
    start++;
  }
  while (end > start && trimmable(text[end - 1])) {
    end--;
  }
  return text.substring(start, end);
}

final RegExp _letterOrDigit = RegExp(r'^[\p{L}\p{N}]+$', unicode: true);
final RegExp _letter = RegExp(r'\p{L}', unicode: true);

/// A letter is needed, or "Screenshot 12.30" would count as having one.
bool _isExtension(String text) =>
    text.isNotEmpty &&
    text.length <= 16 &&
    _letterOrDigit.hasMatch(text) &&
    _letter.hasMatch(text);

String? _extensionOf(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0) return null;
  final ext = name.substring(dot + 1);
  return _isExtension(ext) ? ext : null;
}

String _capBytes(String text, int maxBytes, String fallback) {
  final out = StringBuffer();
  var bytes = 0;
  for (final cp in text.runes) {
    final size = cp < 0x80
        ? 1
        : cp < 0x800
        ? 2
        : cp < 0x10000
        ? 3
        : 4;
    if (bytes + size > maxBytes) break;
    out.writeCharCode(cp);
    bytes += size;
  }
  final capped = _trimDotsAndSpace(out.toString());
  return capped.isEmpty ? fallback : capped;
}
