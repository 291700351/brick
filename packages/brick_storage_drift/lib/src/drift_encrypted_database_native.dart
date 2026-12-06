import 'dart:io';

import 'package:brick_storage_security/brick_storage_security.dart';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/native.dart';

import 'drift_sqlcipher_setup.dart';

/// 原生平台不支持 Web 加密数据库；调用时抛出不支持异常。
Future<QueryExecutor> openWeb({
  required String wasmUrl,
  required String databaseName,
  required EncryptionKeyProvider keyProvider,
  required bool logStatements,
}) => throw UnsupportedError('Web encrypted Drift databases are unavailable.');

/// 在原生平台打开使用 SQLite3MultipleCiphers 加密的数据库。
Future<QueryExecutor> openNative({
  required String path,
  required EncryptionKeyProvider keyProvider,
  required bool logStatements,
}) async {
  final key = await deriveEncryptionKey(keyProvider);
  return NativeDatabase.createInBackground(
    File(path),
    logStatements: logStatements,
    setup: (database) => configureSqlCipher(database, key),
  );
}
