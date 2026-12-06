# brick_storage_hive

`brick_storage_hive` 将 Hive box 适配为 `brick_repository` 的 KV 本地存储契约，支持普通 box 和加密 box。

## 安装

```yaml
dependencies:
  brick_repository:
    path: packages/brick_repository
  brick_storage_hive:
    path: packages/brick_storage_hive
```

## 使用已打开的 box

先调用 `BrickHive.initialize()`。该方法会在 Android、iOS 和桌面平台使用应用文档目录初始化 Hive；Web 无需初始化，Hive 会使用浏览器存储。可选的 `subDir` 用于指定应用文档目录下的子目录；原生平台也可以传入 `path` 使用完整目录，两者不能同时传入。

```dart
await BrickHive.initialize(subDir: 'brick');
final box = await Hive.openBox<dynamic>('settings');
final source = HiveKVLocalSource(box: box);
final settings = Repository(kvSource: source);

await settings.kvSave('theme', 'dark');
final result = await settings.kvGet<String>('theme');
```

自定义 Hive 类型需在写入前注册 adapter。对于不能直接保存的业务模型，可通过 `encode` 和 `decode` 参数转换数据；因为一个 source 可以保存多种值，这两个回调接收和返回 `Object?`，需要时可根据运行时类型分派。读取时若解码后的值与 `get<T>` 请求类型不匹配，操作会返回失败结果。

桌面应用如需使用自定义数据目录，可调用 `await BrickHive.initialize(path: directory.path)`。Web 平台会忽略目录参数，使用 Hive 的浏览器存储。

## 在应用启动时初始化一次

`openEncrypted` 是异步操作，因为它需要派生密钥并打开 Hive box。不要在每次读写或页面构建时调用它；在应用启动/依赖组装阶段等待一次，再将已打开的数据源注入仓库并复用：

```dart
class SettingsRepository extends Repository {
  SettingsRepository(this._source) : super(kvSource: _source);

  final HiveKVLocalSource _source;

  static Future<SettingsRepository> open(
    EncryptionKeyProvider keyProvider,
  ) async {
    final source = await HiveKVLocalSource.openEncrypted(
      boxName: 'settings',
      keyProvider: keyProvider,
    );
    return SettingsRepository(source);
  }

  Future<void> close() => _source.close();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BrickHive.initialize(subDir: 'brick');
  final settings = await SettingsRepository.open(
    SecureStorageEncryptionKeyProvider(),
  );
  runApp(MyApp(settings: settings));
}
```

应用生命周期内共享同一个 `SettingsRepository` 实例（例如通过应用根组件或依赖注入容器提供），页面只调用 `settings.kvGet<String>(...)`、`settings.kvSave(...)`，不会重新打开 box。KV 数据源不绑定单一值类型，同一个 box 可按 key 存储多种 Hive 支持的类型；读取时在 `get<T>` / `kvGet<T>` 指定预期类型，类型不匹配会返回失败结果。应用存储作用域结束时关闭该仓库/数据源。

## 关闭和资源所有权

通过 `HiveKVLocalSource.openEncrypted` 打开的 box 归该数据源所有，作用域结束时调用 `await source.close()` 释放。通过 `HiveKVLocalSource(box: box)` 注入的 box 默认仍由调用方所有，因此关闭 source 不会关闭 box；如果希望 source 接管该 box，可设置 `ownsBox: true`。

```dart
final source = await HiveKVLocalSource.openEncrypted(
  boxName: 'private-settings',
  keyProvider: keyProvider,
);
final settings = Repository(kvSource: source);
try {
  await settings.kvSave('theme', 'dark');
} finally {
  await source.close();
}
```

应用整体退出或测试清理时，也可调用 `await BrickHive.close()` 关闭 Hive 管理的所有 box。全局关闭会影响所有使用中的 box，应避免在单个页面退出时调用。

## 加密 box

加密 box 也必须在初始化后打开：

```dart
await BrickHive.initialize();
final keyProvider = SecureStorageEncryptionKeyProvider();
final source = await HiveKVLocalSource.openEncrypted(
  boxName: 'private-settings',
  keyProvider: keyProvider,
);
```

加密密钥由 `brick_storage_security` 根据口令和 salt 派生。口令和 salt 必须稳定，否则无法打开已有数据。加密不会自动转换已有明文 box，请使用新的 box 名称并由应用执行迁移。Web 端的 secure storage 需要 HTTPS 或 localhost；浏览器运行时的密钥不应视为可抵御 XSS 的安全边界。

`clear()` 会删除 box 内的所有条目，请为此数据源使用独立 box。

## 验证

```sh
flutter test
flutter analyze
```
