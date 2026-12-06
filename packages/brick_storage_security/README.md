# brick_storage_security

`brick_storage_security` 为本地加密适配器提供口令接口和 PBKDF2-HMAC-SHA256 密钥派生方法。Hive 和 Drift 加密实现可共享同一个口令提供器。

## 安装

```yaml
dependencies:
  brick_storage_security:
    path: packages/brick_storage_security
```

## 提供口令

应用自行安全管理口令时使用 `ProvidedEncryptionKeyProvider`：

```dart
final provider = ProvidedEncryptionKeyProvider(
  passwordFromSecureSource,
  salt: '稳定且可长期保存的 salt',
);
final key = await deriveEncryptionKey(provider);
```

口令可以是任意长度的字符串。加密数据必须使用相同口令和相同 salt 才能读取；salt 变更会导致无法派生原密钥。不要将口令硬编码到源码、日志或版本控制。

也可以使用 `SecureStorageEncryptionKeyProvider` 从 `flutter_secure_storage` 读取已有口令，或在首次使用时生成并保存随机口令。Web 应用需通过 HTTPS 或 localhost 提供，以满足平台安全存储要求。

`deriveEncryptionKey` 返回 32 字节密钥。正常使用时应将 provider 传给 `HiveKVLocalSource.openEncrypted` 或 `DriftEncryptedDatabase`，不必自行处理派生密钥。

## 验证

```sh
flutter test
flutter analyze
```
