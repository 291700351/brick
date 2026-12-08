# Flutter Brick

Flutter Brick 是一组可组合的 Flutter 基础功能套件，提供 ViewModel 生命周期管理、多状态页面、响应式组件、Dio HTTP 配置、类型化路由、统一结果与异常处理，以及可插拔的本地存储契约和适配器。

仓库采用多 package 结构。根 package `brick` 聚合并重新导出所有功能；应用也可以只依赖实际使用的子 package。

## 功能概览

- **多状态页面**：提供加载中、成功、空数据和错误状态，以及可替换的默认状态组件。
- **ViewModel**：管理页面状态和生命周期；异步任务统一映射异常，释放后忽略过期任务的结果。
- **响应式组件**：`Rx`、`RxList` 和 `Obx` 基于 Flutter `Listenable` 自动收集依赖。
- **HTTP**：使用 `HttpBuilder` 配置 Dio，并通过 `HttpHelper` 管理默认客户端。
- **类型化路由**：使用 `BrickRoute` 对象声明路由并进行导航，避免到处传递路由字符串。
- **统一结果与异常**：通过 `Result<T>`、`AppException` 和 `ExceptionMapper` 统一处理操作结果。
- **本地存储**：Repository 契约与 Hive、Drift 适配器分包；加密支持任意长度字符串口令。

## 安装与初始化

如需全部功能，可通过 Git 引用根 package：

```yaml
dependencies:
  brick:
    git:
      url: https://github.com/291700351/brick.git
      # 可选：固定到具体分支、tag 或 commit
      # ref: main
```

根 package 使用仓库内相对路径依赖其子 package，因此无需将 Brick 的各子 package 发布到 pub.dev。应用也可只引用仓库中的单独功能 package。

在应用入口初始化全局 HTTP 客户端和默认状态组件：

```dart
import 'package:brick/brick.dart';

void main() {
  Brick.initialize(
    httpBuilder: HttpBuilder()
      ..baseUrl('https://api.example.com'),
  );
  runApp(const MyApp());
}
```

未指定状态组件时使用内置的加载中、空数据和错误界面。可通过 `loadingBuilder`、`emptyBuilder` 和 `errorBuilder` 替换。错误状态构建器会收到当前页面绑定的 ViewModel，可将 `vm.onRetry` 绑定到重试按钮；页面 ViewModel 通过覆盖 `onRetry()` 实现自己的重试逻辑。`StatelessLayout` 不持有 ViewModel，因此不提供页面级重试。

## 类型化路由

在应用中声明路由对象，并通过这些对象跳转：

```dart
class AppRoutes {
  static final home = BrickRoute.noArgs(
    path: '/',
    builder: (context, state) => const HomePage(),
  );

  static final user = BrickRoute.withArgs<({String id})>(
    path: '/users/:id',
    pathParameters: (args) => {'id': args.id},
    builder: (context, state) =>
        UserPage(id: state.pathParameters['id']!),
  );
}

Brick.initialize(
  httpBuilder: HttpBuilder().baseUrl('https://api.example.com'),
  routes: [AppRoutes.home, AppRoutes.user],
);

MaterialApp.router(routerConfig: BrickRouter.router);
AppRoutes.home.go();
AppRoutes.user.push((id: '42'));
```

`BrickRoute.withArgs<T>` 用泛型约束目标路由参数；`pathParameters` 负责将业务参数映射到 URL 路径参数。返回页面使用 `BrickRouter.pop()`。也可在初始化时配置初始地址、路由观察器及重定向逻辑。

## ViewModel 与页面状态

`ViewModel.launch` 会先显示加载状态，随后更新成功或错误状态；异常转换为 `AppException` 并保存在 ViewModel 状态中，不会重新抛出。并发任务仅允许最新启动的任务更新状态。任务无法保证会被底层取消，但 ViewModel 释放后会忽略任务结果。

```dart
class UserViewModel extends ViewModel {
  @override
  void onRetry() => launch(load);

  Future<void> load() async {
    // 在此加载页面数据。
  }
}
```

页面默认创建并释放自己的 ViewModel。若要在页面 State 重建时保留实例，可在页面之外创建 `ViewModelStore` 并传给 `SimpleStatePage`；作用域结束时调用 `store.clear()`。需要同时创建多个同类型实例时，传入不同的 `viewModelKey`。

更多示例与生命周期说明见 [`brick_viewmodel`](./packages/brick_viewmodel) 和 [`brick_ui`](./packages/brick_ui) 的说明文档。

## 国际化

Brick 内置运行时文案由独立的 [`brick_localization`](./packages/brick_localization) package 管理，当前支持简体中文和英语。应用可配置 Brick 的本地化 delegates 和支持语言；未接入时默认文案回退为简体中文。服务器下发的错误消息会原样保留。

```dart
MaterialApp(
  localizationsDelegates: BrickLocalizations.localizationsDelegates,
  supportedLocales: BrickLocalizations.supportedLocales,
  home: const MyHomePage(),
)
```

自定义错误控件中，可通过 `exception.messageFor(Localizations.localeOf(context))` 获取当前语言的 Brick 内置错误消息。

## 依赖注入

独立 package [`brick_di`](./packages/brick_di) 提供轻量级依赖容器、代码生成和 Widget 页面作用域，支持单例、工厂、作用域自动释放与测试覆盖。可使用 `brick_di_generator` 在唯一的 `@AppModule` 入口扫描指定源码目录（默认 `lib/`）下的 `@Injectable` 类型并生成一份注册文件；页面可通过独立的 `DependencyScope` 获取和释放子容器，DI package 不依赖具体路由库或 Brick UI。

```dart
final container = DependencyContainer();
container.registerSingleton<ApiClient>(ApiClient());
container.registerFactory<UserRepository>(
  (di) => UserRepository(di.get<ApiClient>()),
);

final repository = container.get<UserRepository>();
```

应用退出时调用 `await container.close()` 释放容器及作用域管理的资源。

在页面路由 builder 中使用 `DependencyScope(parent: ..., child: ...)` 创建页面级子容器；Widget 移除后会自动关闭。`DependencyScope.value` 可将根容器提供给应用子树，但根容器仍由应用显式关闭。

## 本地存储

Repository 抽象位于 `brick_repository`，不依赖具体存储引擎。KV 契约 `KVLocalSource` 在方法上声明值类型，同一数据源可保存多种类型；`TableLocalSource<T, ID>` 的实体和主键类型留在类上，因为一个表源对应固定表结构。内置适配器分别位于 `brick_storage_hive` 和 `brick_storage_drift`，`brick_storage` 是兼容聚合入口。

上层业务不需要每次操作都传入数据源。可按业务域继承非泛型 `Repository`，在构造时注入 KV 和表数据源；数据类型和主键类型在具体操作方法上声明：

```dart
class UserRepository extends Repository {
  UserRepository({
    required KVLocalSource settings,
    required TableLocalSource<User, int> users,
  }) : super(kvSource: settings, tableSource: users);
}

final repository = UserRepository(
  settings: hiveSettingsSource,
  users: driftUsersSource,
);
await repository.kvSave('theme', 'dark');
final theme = await repository.kvGet<String>('theme');
final user = await repository.tableFindById<User, int>(42);
```

子类只依赖 `KVLocalSource` / `TableLocalSource` 契约，不用知道底层是 Hive、Drift 还是其他适配器；`Repository` 本身不绑定某一种数据类型。

通过 `BrickHive.initialize()` 统一初始化 Hive：Android、iOS 和桌面端使用应用文档目录，Web 端跳过路径初始化并使用浏览器存储。初始化须在打开普通或加密 box 前完成。

`HiveKVLocalSource.openEncrypted()` 是异步操作，只需在应用启动时等待一次。创建业务仓库的异步工厂可以打开数据源并注入父类，随后在应用作用域内复用仓库实例；不要在页面构建或每次读写时重新打开 box。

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

`MyApp` 及其页面复用注入的 `settings`，例如 `settings.kvSave('theme', 'dark')` 和 `settings.kvGet<String>('theme')`。在应用存储作用域结束时调用 `settings.close()`。

Hive 自定义对象需先注册相应 adapter，也可通过 `encode` 和 `decode` 映射业务模型。Hive 数据源的 `clear()` 会清空整个 box，建议为每个数据源使用独立 box。Drift 适配器使用生成的表、实体转换器和主键表达式；分页页码从 1 开始，建议配置排序函数以保证分页稳定。默认批量方法逐条执行且不会回滚，具体适配器可实现事务批量操作。

数据源拥有的资源应在作用域结束时调用 `await source.close()` 释放。由 `openEncrypted` 打开的 Hive box 归数据源所有；直接传入构造器的 box 默认由调用方所有，不会被 source 关闭。`DriftTableLocalSource` 借用外部数据库，调用 `source.close()` 不会关闭数据库；数据库创建者需在数据库作用域结束时调用 `await database.close()`。只有应用整体退出或测试清理时才使用 `BrickHive.close()`，因为它会关闭所有 Hive box。

### 本地存储加密

Hive 可通过 `HiveKVLocalSource.openEncrypted` 加密 box；Drift 可通过 `DriftEncryptedDatabase` 使用 SQLCipher 兼容模式加密整个数据库。加密口令支持任意长度的字符串，并通过 PBKDF2-HMAC-SHA256 派生固定长度密钥。

可使用 `SecureStorageEncryptionKeyProvider` 在平台安全存储中生成并复用口令，或使用 `ProvidedEncryptionKeyProvider` 提供应用自行管理的口令。相同数据必须使用相同口令和 salt 解密；不要将口令硬编码或提交到版本控制。已有明文数据不会自动迁移为加密数据。

原生 Drift 加密需要宿主应用按 [`brick_storage_drift`](./packages/brick_storage_drift) 文档配置 SQLite3MultipleCiphers hook。Web 需要提供相应的 `sqlite3mc.wasm` 文件。加密扩展未加载或密钥错误时，数据库打开会失败，不会回退到明文数据库。

## Package 一览

| Package | 职责 |
| --- | --- |
| [`brick_di`](./packages/brick_di) | 轻量依赖注入容器、代码生成、页面作用域和资源释放 |
| [`brick_di_generator`](./packages/brick_di_generator) | 扫描依赖注解并生成容器注册代码 |
| [`brick_foundation`](./packages/brick_foundation) | `Result`、异常映射、错误码和页面状态 |
| [`brick_http`](./packages/brick_http) | Dio 配置构建器和默认 HTTP 客户端 |
| [`brick_navigation`](./packages/brick_navigation) | 类型化 GoRouter 路由与导航 |
| [`brick_viewmodel`](./packages/brick_viewmodel) | ViewModel 生命周期、异步任务和响应式组件 |
| [`brick_ui`](./packages/brick_ui) | 多状态页面和默认状态控件 |
| [`brick_repository`](./packages/brick_repository) | KV/Table 契约、Repository 和缓存策略 |
| [`brick_storage_security`](./packages/brick_storage_security) | 加密口令提供与密钥派生 |
| [`brick_storage_hive`](./packages/brick_storage_hive) | Hive KV 适配器 |
| [`brick_storage_drift`](./packages/brick_storage_drift) | Drift 表适配器与加密数据库 |
| [`brick_storage`](./packages/brick_storage) | 存储相关 package 的兼容聚合入口 |

## 测试与静态分析

在根目录运行跨功能回归测试：

```sh
flutter test
flutter analyze
```

子 package 的测试应在对应目录运行，例如：

```sh
cd packages/brick_repository
flutter test
flutter analyze
```

各 package 的文档还包含对应功能的单独使用方式。
