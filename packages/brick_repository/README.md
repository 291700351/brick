# brick_repository

`brick_repository` 提供与具体数据库无关的本地存储契约、Repository 操作和缓存策略。它不依赖 Hive 或 Drift，因此可单独使用并为其他存储引擎实现适配器。

## 安装

```yaml
dependencies:
  brick_repository:
    path: packages/brick_repository
```

使用 monorepo 以外的本地检出时，将 `path` 改为此 package 的实际目录。该 package 当前依赖仓库中的 `brick_foundation`，尚未配置为可独立发布到 pub.dev。

## 实现数据源

键值存储继承非泛型 `KVLocalSource`，在 `get<T>`、`save<T>`、`getAll<T>` 和 `saveAll<T>` 等方法上声明值类型，因此同一个 KV 数据源可以保存不同类型。表结构存储继承 `TableLocalSource<T, ID>`：单个数据源对应固定表结构，实体和主键类型应留在类上。

KV 数据源需要实现泛型方法 `get<T>`、`save<T>` 以及 `delete`、`getTs`、`setTs`、`deleteTs` 和 `clear`。读操作应在存储值与请求类型不匹配时返回失败结果，而不是错误地返回该值。基类还提供 `containsKey`、批量读取和保存、删除数据及过期时间等默认方法。允许保存 null 的后端应覆盖 `containsKey`，避免默认实现将 null 误判为不存在。

表数据源需要实现 `insert`、`deleteById`、`update`、`findById`、`findAll`、`findPage` 和 `clear`。基类提供批量插入和删除、存在性判断及记录计数。默认批量方法逐条执行，部分成功后发生失败时不会回滚；支持事务的适配器应覆盖对应方法。

`LocalSource.close()` 用于释放数据源拥有的异步资源，默认实现为空操作。适配器应明确资源所有权：拥有的资源在覆盖实现中关闭；借用外部资源时不应擅自关闭，外部所有者仍负责释放。

## Repository 与缓存策略

业务仓库建议通过 `RepositoryStorage` 接收存储依赖，不直接持有 Hive、Drift 或具体数据源实例：

```dart
class UserRepository extends Repository {
  UserRepository(RepositoryStorage storage) : super(storage: storage);
}

final repository = UserRepository(
  const RepositoryStorage(
    // 由存储聚合包创建并注入具体 KV/Table 数据源。
  ),
);
```

`Repository` 提供 KV 和表操作的统一入口，也可以通过 `fetch` 组合远端、本地和缓存操作。内置 `DataStrategy` 包含：

- `remoteOnly`：只访问远端。
- `localOnly`：只访问本地。
- `remoteFirst`：远端优先，失败时尝试本地。
- `localFirst`：本地命中立即返回，并在后台刷新远端；未命中时等待远端。

`CachePolicy` 用于启用或关闭缓存，并可设置最大有效时长。缓存 TTL 以绝对过期时间保存。`localFirst` 可设置 `cacheKey` 合并相同类型、相同键的并发远端请求。

## 继承 Repository 操作存储

`Repository` 是非泛型类，可同时接收 KV 和表数据源。业务层按数据域继承它，在子类构造时注入契约；KV 值类型在具体操作方法上声明。表数据源保留单表的实体与主键类型，无需在每次读写时传数据源，也无需感知 Hive、Drift 等后端实现。

```dart
class UserRepository extends Repository {
  UserRepository({
    required KVLocalSource settings,
    required TableLocalSource<User, int> users,
  }) : super(kvSource: settings, tableSource: users);
}

final users = UserRepository(
  settings: hiveSettingsSource,
  users: driftUsersSource,
);
await users.kvSave('theme', 'dark');
final theme = await users.kvGet<String>('theme');
await users.tableInsert(user);
final user = await users.tableFindById<User, int>(42);
```

只需要其中一种存储时，仅注入相应数据源即可。若未配置某类数据源，该类操作会返回明确失败结果。

## 内置适配器

- [`brick_storage_hive`](../brick_storage_hive)：Hive KV 数据源。
- [`brick_storage_drift`](../brick_storage_drift)：Drift 表数据源和加密数据库入口。
- [`brick_storage`](../brick_storage)：上述 package 的兼容聚合 facade。

## 验证

在此目录执行契约与 Repository 测试：

```sh
flutter test
flutter analyze
```
