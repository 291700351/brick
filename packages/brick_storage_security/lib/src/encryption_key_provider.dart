import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 为本地加密存储适配器提供口令及密钥派生 salt。
abstract interface class EncryptionKeyProvider {
  /// 异步获取口令。
  Future<String> getPassword();

  /// 从口令派生二进制密钥时使用的 salt。
  ///
  /// 加密数据需要持续可读期间，必须保持该值不变。
  String get salt;
}

/// 使用应用自行管理的任意字符串口令。
///
/// 应用负责从安全来源读取并保护该口令。
class ProvidedEncryptionKeyProvider implements EncryptionKeyProvider {
  final String _password;

  @override
  final String salt;

  /// 使用 [password] 创建提供器；可通过 [salt] 指定稳定的派生盐值。
  ProvidedEncryptionKeyProvider(
    String password, {
    this.salt = defaultEncryptionSalt,
  }) : _password = password;

  /// 返回构造时提供的口令。
  @override
  Future<String> getPassword() async => _password;
}

/// 从平台安全存储读取口令；不存在时生成随机口令并持久化。
///
/// Web 平台要求页面通过 HTTPS 或 localhost 提供。
class SecureStorageEncryptionKeyProvider implements EncryptionKeyProvider {
  /// 用于保存生成口令的安全存储实例。
  final FlutterSecureStorage storage;

  /// 安全存储中用于存取口令的键名。
  final String keyName;
  Future<String>? _pendingPassword;

  @override
  final String salt;

  /// 创建安全存储口令提供器。
  ///
  /// 可传入自定义 [storage]、[keyName] 和稳定的 [salt]。
  SecureStorageEncryptionKeyProvider({
    FlutterSecureStorage? storage,
    this.keyName = 'brick.encryption.key.v1',
    this.salt = defaultEncryptionSalt,
  }) : storage = storage ?? const FlutterSecureStorage();

  /// 获取已有口令，或生成并保存新的随机口令。
  @override
  Future<String> getPassword() async {
    final pending = _pendingPassword ??= _readOrCreatePassword();
    try {
      return await pending;
    } catch (_) {
      if (identical(_pendingPassword, pending)) _pendingPassword = null;
      rethrow;
    }
  }

  Future<String> _readOrCreatePassword() async {
    final stored = await storage.read(key: keyName);
    if (stored != null) return stored;

    final random = Random.secure();
    final password = base64UrlEncode(
      List<int>.generate(32, (_) => random.nextInt(256), growable: false),
    );
    await storage.write(key: keyName, value: password);
    return password;
  }
}

/// 未指定自定义 salt 时使用的默认值。
const String defaultEncryptionSalt = 'brick-storage-encryption-v1';
