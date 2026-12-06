# brick_storage_drift

`brick_storage_drift` 提供 Drift 表数据源适配器，以及 SQLCipher 兼容的原生/Web 加密数据库执行器。数据库 schema、迁移和实体定义仍由宿主应用的 Drift database 管理。

## 安装

```yaml
dependencies:
  drift: ^2.35.4
  brick_repository:
    path: packages/brick_repository
  brick_storage_drift:
    path: packages/brick_storage_drift
```

使用 Web WASM 示例时还需直接依赖 `sqlite3`：

```yaml
dependencies:
  sqlite3: ^3.5.2
```

使用加密数据库时添加：

```yaml
dependencies:
  brick_storage_security:
    path: packages/brick_storage_security
```

```yaml
dev_dependencies:
  drift_dev: ^2.35.4
```

宿主应用还需添加与项目兼容的 `build_runner`，用于生成自己的表和数据库代码。

## 1. 定义应用数据库

下面是最小结构示意。`UserRow`、`Users`、`UsersCompanion` 和 `_$AppDatabase` 通常由 `drift_dev` 从应用的表定义生成。

```dart
import 'package:drift/drift.dart';

part 'app_database.g.dart';

class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
}

@DriftDatabase(tables: [Users])
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 1;
}
```

无论加密或非加密，后续创建 `DriftTableLocalSource` 和调用 Repository 的方式相同；区别只在于传给 `AppDatabase` 的 `QueryExecutor` 如何创建。

## 2. 非加密数据库

### Android、iOS、macOS、Linux、Windows

用 Drift 自带的 `NativeDatabase` 创建普通 SQLite 执行器，然后交给应用数据库：

```dart
import 'dart:io';

import 'package:drift/native.dart';

final database = AppDatabase(
  NativeDatabase.createInBackground(File(databasePath)),
);
```

`databasePath` 应由宿主应用选择并提供，例如放在应用支持目录下。此方式是**明文 SQLite**，不需要 SQLCipher hook 或加密密钥。

### Web

Drift WebAssembly 后端需要宿主应用部署普通 SQLite 的 `sqlite3.wasm`，并用 IndexedDB 文件系统持久化：

```dart
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

Future<AppDatabase> openWebDatabase() async {
  final sqlite = await WasmSqlite3.loadFromUrl(
    Uri.parse('/sqlite3.wasm'),
  );
  final fileSystem = await IndexedDbFileSystem.open(
    dbName: 'brick_app_files',
  );
  sqlite.registerVirtualFileSystem(fileSystem, makeDefault: true);

  final executor = WasmDatabase(
    sqlite3: sqlite,
    path: 'app.sqlite',
    fileSystem: fileSystem,
  );
  return AppDatabase(executor);
}
```

Web 的 `sqlite3.wasm` 必须与 `sqlite3` / Drift 版本相匹配。WASM 文件应通过应用服务器静态资源部署，且服务器需正确支持 WASM MIME 类型。此示例是**未加密数据库**；IndexedDB 中的数据库文件为明文。

## 3. 加密数据库

### 原生平台

使用 `DriftEncryptedDatabase.openNative` 获取加密执行器，再传给应用自己的 database：

```dart
import 'package:brick_storage_drift/brick_storage_drift.dart';
import 'package:brick_storage_security/brick_storage_security.dart';

Future<AppDatabase> openEncryptedNativeDatabase(
  String databasePath,
  EncryptionKeyProvider keyProvider,
) async {
  final executor = await DriftEncryptedDatabase.openNative(
    path: databasePath,
    keyProvider: keyProvider,
  );
  return AppDatabase(executor);
}
```

宿主应用必须将原生 SQLite 配置为 SQLite3MultipleCiphers。在宿主 `pubspec.yaml` 中添加：

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

按宿主平台及 SQLite3MultipleCiphers 的配置要求完成 native assets 构建。若加密扩展未加载、口令不正确或数据库格式不兼容，打开会失败，不会回退到明文。

### Web

Web 端需部署由 SQLite3MultipleCiphers 构建的 `sqlite3mc.wasm`，并将其 URL 传给 `openWeb`：

```dart
Future<AppDatabase> openEncryptedWebDatabase(
  EncryptionKeyProvider keyProvider,
) async {
  final executor = await DriftEncryptedDatabase.openWeb(
    wasmUrl: '/sqlite3mc.wasm',
    databaseName: 'brick_app_encrypted',
    keyProvider: keyProvider,
  );
  return AppDatabase(executor);
}
```

该实现把加密数据库文件持久化到 IndexedDB。`databaseName` 标识独立的 IndexedDB 文件系统；需要保持稳定，后续才能再次打开同一数据库。

加密口令支持任意长度字符串，通过 `brick_storage_security` 从口令派生密钥。示例中 `keyProvider` 可由 `SecureStorageEncryptionKeyProvider()` 创建，也可由应用实现 `EncryptionKeyProvider` 提供口令。必须长期保持口令和 salt 一致；不要将口令硬编码、提交到源码或写入日志。Web 上的口令存储和数据库加密不能抵御同源脚本/XSS 攻击，不能替代服务端授权或安全会话设计。

## 4. 通过 Repository 读写表

将应用数据库的表适配为 `TableLocalSource`，再注入非泛型 `Repository`。数据源和数据库由应用作用域创建并复用，不要在每次查询时重新打开数据库：

```dart
final users = DriftTableLocalSource<User, int, $UsersTable, UserRow>(
  database: database,
  table: database.users,
  toRow: (user) => UsersCompanion.insert(name: user.name),
  fromRow: (row) => User(id: row.id, name: row.name),
  whereId: (table, id) => table.id.equals(id),
  orderBy: (table) => [(row) => OrderingTerm.asc(row.id)],
);

final userRepository = Repository(tableSource: users);
await userRepository.tableInsert(user);
final result = await userRepository.tableFindById<User, int>(user.id);
final page = await userRepository.tableFindPage<User>(
  page: 1,
  pageSize: 20,
);
```

请按实际业务模型、生成表类型和 Companion 构造函数调整示例中的 `User` / `UserRow`。分页页码从 1 开始；建议提供 `orderBy` 以确保分页稳定。`insertAll` 在 Drift 实现中使用事务。

## 资源释放

`DriftTableLocalSource` 借用传入的 `GeneratedDatabase`，不拥有数据库连接；关闭存储作用域时由创建者调用：

```dart
await database.close();
```

无论执行器是普通 SQLite 还是 `DriftEncryptedDatabase` 创建，都由 `AppDatabase` 管理并随数据库一起关闭。不要因为页面退出就关闭仍被其他页面或仓库使用的共享数据库。

## 验证

```sh
flutter analyze
```
