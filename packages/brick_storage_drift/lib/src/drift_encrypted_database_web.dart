import 'package:brick_storage_security/brick_storage_security.dart';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

import 'drift_sqlcipher_setup.dart';

/// 在 Web 平台打开加密数据库时抛出不支持异常。
Future<QueryExecutor> openNative({
  required String path,
  required EncryptionKeyProvider keyProvider,
  required bool logStatements,
}) =>
    throw UnsupportedError('Native encrypted Drift databases are unavailable.');

/// 使用 WASM SQLite3MultipleCiphers 创建持久化加密数据库。
Future<QueryExecutor> openWeb({
  required String wasmUrl,
  required String databaseName,
  required EncryptionKeyProvider keyProvider,
  required bool logStatements,
}) async {
  final key = await deriveEncryptionKey(keyProvider);
  final sqlite = await WasmSqlite3.loadFromUrlString(wasmUrl);
  final fileSystem = await IndexedDbFileSystem.open(dbName: databaseName);
  sqlite.registerVirtualFileSystem(fileSystem, makeDefault: true);

  return WasmDatabase(
    sqlite3: sqlite,
    path: '$databaseName.sqlite',
    fileSystem: fileSystem,
    logStatements: logStatements,
    setup: (database) => configureSqlCipher(database, key),
  );
}
