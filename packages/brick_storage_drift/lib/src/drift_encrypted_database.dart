import 'package:brick_storage_security/brick_storage_security.dart';

import 'package:drift/drift.dart' show QueryExecutor;

import 'drift_encrypted_database_stub.dart'
    if (dart.library.io) 'drift_encrypted_database_native.dart'
    if (dart.library.js_interop) 'drift_encrypted_database_web.dart'
    as implementation;

/// 使用 SQLite3MultipleCiphers 的 SQLCipher 模式打开 Drift 加密数据库。
///
/// 宿主应用必须配置 sqlite3 原生资源 hook 以使用 SQLite3MultipleCiphers。
/// Web 应用必须提供 `sqlite3mc.wasm` 资源，并将其 URL 传给 [openWeb]。
class DriftEncryptedDatabase {
  /// 禁止直接创建实例。
  DriftEncryptedDatabase._();

  /// 在 Android、iOS、macOS、Linux 或 Windows 上打开原生加密数据库。
  ///
  /// [path] 是数据库文件路径，[keyProvider] 提供加密口令。可通过
  /// [logStatements] 开启 SQL 语句日志。
  static Future<QueryExecutor> openNative({
    required String path,
    required EncryptionKeyProvider keyProvider,
    bool logStatements = false,
  }) => implementation.openNative(
    path: path,
    keyProvider: keyProvider,
    logStatements: logStatements,
  );

  /// 加载 SQLite3MultipleCiphers WASM 并打开持久化加密数据库。
  ///
  /// 应用需将 SQLite3MultipleCiphers 构建为 `sqlite3mc.wasm` 并提供访问。
  /// 数据库存储在 IndexedDB 中，数据库文件保持加密。
  /// [wasmUrl] 为 WASM 资源地址，[databaseName] 为 IndexedDB 数据库名称。
  static Future<QueryExecutor> openWeb({
    required String wasmUrl,
    required String databaseName,
    required EncryptionKeyProvider keyProvider,
    bool logStatements = false,
  }) => implementation.openWeb(
    wasmUrl: wasmUrl,
    databaseName: databaseName,
    keyProvider: keyProvider,
    logStatements: logStatements,
  );
}
