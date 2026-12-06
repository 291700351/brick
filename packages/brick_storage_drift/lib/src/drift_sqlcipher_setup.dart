import 'dart:typed_data';

import 'package:sqlite3/common.dart';

/// 配置 SQLCipher 模式和加密密钥，并验证加密扩展已正确加载。
///
/// 如果当前 SQLite 构建不支持 SQLCipher，或数据库无法使用该密钥打开，
/// 则抛出异常而不会回退到明文模式。
void configureSqlCipher(CommonDatabase database, Uint8List key) {
  database.execute("PRAGMA cipher = 'sqlcipher';");
  final cipher = database.select('PRAGMA cipher;');
  if (cipher.isEmpty) {
    throw StateError(
      'SQLite3MultipleCiphers is unavailable. Configure it for this platform; '
      'refusing to open an unencrypted Drift database.',
    );
  }

  database.execute('PRAGMA legacy = 4;');
  final keyHex = key
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  database.execute('PRAGMA key = "x\'$keyHex\'";');
  database.select('SELECT count(*) FROM sqlite_master;');
}
