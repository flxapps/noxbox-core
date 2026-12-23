import 'dart:math';
import 'dart:typed_data';

import 'object_store.dart';

/// [start] to [end] of [bytes], both inclusive, as an HTTP range reads them:
/// an open end runs to the last byte, an end past it stops there. A store
/// whose server sent the whole object for a ranged read cuts it with this.
/// Throws the 416 a server would for a start past the end.
Uint8List sliceForRange(Uint8List bytes, int? start, int? end) {
  final s = start ?? 0;
  final e = end == null ? bytes.length - 1 : min(end, bytes.length - 1);
  if (s > e || s >= bytes.length) {
    throw StoreException('range not satisfiable', statusCode: 416);
  }
  return Uint8List.sublistView(bytes, s, e + 1);
}
