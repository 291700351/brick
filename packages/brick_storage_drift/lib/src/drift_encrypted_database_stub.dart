import 'package:brick_storage_security/brick_storage_security.dart';

import 'package:drift/drift.dart' show QueryExecutor;

/// 在不支持的目标平台上尝试打开原生加密数据库时抛出异常。
Future<QueryExecutor> openNative({
  required String path,
  required EncryptionKeyProvider keyProvider,
  required bool logStatements,
}) =>
    throw UnsupportedError('Native encrypted Drift databases are unavailable.');

/// 在不支持的目标平台上尝试打开 Web 加密数据库时抛出异常。
Future<QueryExecutor> openWeb({
  required String wasmUrl,
  required String databaseName,
  required EncryptionKeyProvider keyProvider,
  required bool logStatements,
}) => throw UnsupportedError('Web encrypted Drift databases are unavailable.');
