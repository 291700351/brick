# brick_storage

`brick_storage` 是 Brick 存储相关 package 的兼容聚合入口，重新导出存储契约、Repository、加密安全工具以及 Hive 和 Drift 适配器。

## 安装

```yaml
dependencies:
  brick_storage:
    path: packages/brick_storage
```

如果只需要其中某项能力，可直接依赖对应 package：

| Package | 用途 |
| --- | --- |
| [`brick_repository`](../brick_repository) | 实现自定义 KV/Table 数据源，使用 Repository 和缓存策略 |
| [`brick_storage_security`](../brick_storage_security) | 提供加密口令及密钥派生 |
| [`brick_storage_hive`](../brick_storage_hive) | 使用 Hive KV 适配器 |
| [`brick_storage_drift`](../brick_storage_drift) | 使用 Drift 表适配器和加密数据库 |

## 快速开始

```dart
import 'package:brick_repository/brick_repository.dart';
import 'package:brick_storage_hive/brick_storage_hive.dart';
import 'package:brick_storage_security/brick_storage_security.dart';

final keyProvider = SecureStorageEncryptionKeyProvider();
final settings = await HiveKVLocalSource.openEncrypted(
  boxName: 'settings',
  keyProvider: keyProvider,
);
final settingsRepository = Repository(kvSource: settings);
await settingsRepository.kvSave('theme', 'dark');
```

Repository 抽象位于 `brick_repository`，不依赖具体存储后端；Hive 和 Drift 实现在各自 package 中。需要自定义 KV 或表存储时，可从 `brick_repository` 单独开始。

加密口令可以是任意长度的字符串。适配器通过 PBKDF2-HMAC-SHA256 派生固定长度密钥；自定义 `salt` 在数据生命周期内必须保持稳定。更多加密配置、平台要求和迁移说明见根目录 [`README.md`](../../README.md)。

## 测试

契约及适配器测试分别维护在所属 package；根目录集成测试覆盖兼容聚合入口：

```sh
cd ../..
flutter test
flutter analyze
```
