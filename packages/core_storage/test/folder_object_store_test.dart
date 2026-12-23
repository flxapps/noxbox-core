import 'dart:io';

import 'package:core_storage/core_storage.dart';

import 'object_store_contract.dart';

void main() {
  final root = Directory.systemTemp.createTempSync('noxbox-folder-store');
  objectStoreContract(
    'FolderObjectStore',
    () => FolderObjectStore(root.path),
    close: (_) => root.deleteSync(recursive: true),
    minPartBytes: 1024,
  );
}
