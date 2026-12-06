# brick_di

`brick_di` 是 Brick 的轻量级依赖注入容器，提供单例、工厂、子作用域和资源释放能力。它是纯 Dart API，不依赖 Flutter UI 或第三方 DI 框架。

## 安装

```yaml
dependencies:
  brick_di:
    path: packages/brick_di
```

使用 monorepo 以外的本地检出时，将 `path` 改为此 package 的实际目录。根聚合 package `brick` 已导出 `brick_di`。

## 注册与解析

```dart
final container = DependencyContainer();

container.registerSingleton<ApiClient>(ApiClient());
container.registerLazySingleton<UserRepository>(
  (di) => UserRepository(di.get<ApiClient>()),
);
container.registerFactory<UserViewModel>(
  (di) => UserViewModel(di.get<UserRepository>()),
);

final viewModel = container.get<UserViewModel>();
```

- `registerSingleton<T>` 注册已有实例。
- `registerLazySingleton<T>` 在第一次解析时创建一次。
- `registerFactory<T>` 每次解析创建新实例。
- 重复注册同一类型会抛出 `DuplicateDependencyException`。
- 工厂通过 `DependencyContainer` 参数解析其他依赖；未注册类型会抛出 `DependencyNotFoundException`，循环依赖会抛出 `CircularDependencyException`。

## 作用域

子作用域优先使用自身的注册，再回退到父容器。关闭子作用域不会释放父容器中的实例：

```dart
final scope = container.createScope();
scope.registerFactory<RequestContext>((_) => RequestContext());
final context = scope.get<RequestContext>();

await scope.close();
```

关闭父容器时会先关闭所有仍打开的子作用域。

## 资源释放与注册覆盖

实现 `Disposable` 或 `Closeable` 的实例会在其所有者容器关闭时自动释放。也可以通过 `dispose` 参数指定释放方法：

```dart
class DatabaseConnection implements Closeable {
  @override
  Future<void> close() async {
    // 释放连接。
  }
}

container.registerSingleton<DatabaseConnection>(DatabaseConnection());
container.registerSingleton<ApiClient>(
  FakeApiClient(),
  override: true,
);

await container.close();
```

工厂创建的可释放对象会由解析它的容器/作用域跟踪，并在该容器关闭时释放。容器关闭会尝试释放全部对象；若有释放失败，最终抛出 `DependencyDisposalException`，其中包含所有释放错误。非 `Disposable` / `Closeable` 对象可传入 `dispose` 回调。

使用 `override: true` 替换注册后，已创建且由容器管理的旧实例仍会在容器关闭时释放。容器关闭后不能再注册或解析依赖。

## 代码生成

在应用中添加生成器和 `build_runner` 开发依赖：

```yaml
dev_dependencies:
  brick_di_generator:
    path: packages/brick_di_generator
  build_runner: ^2.16.0
```

使用唯一的 `@AppModule` 标记生成入口。生成器扫描应用 package 的 `lib/`
目录中所有 `@Injectable` 类，并只生成一份独立注册文件：

```dart
import 'package:brick_di/brick_di.dart';

@AppModule()
class AppDependencies {}

@Injectable(lifetime: DependencyLifetime.singleton)
class UserRepository {
  @Inject()
  UserRepository(this.apiClient);

  final ApiClient apiClient;
}

@Injectable()
class ApiClient {}

@Scoped()
@Injectable()
class UserPageController {}
```

运行生成并注册模块：

```sh
dart run build_runner build
```

```dart
import 'app_module.brick_di.dart';

final root = DependencyContainer()..registerAppDependencies();
final pageScope = root.createScope()..registerAppDependenciesScope();
final repository = root.get<UserRepository>();
final controller = pageScope.get<UserPageController>();
await root.close();
```

`@Inject` 可用于构造函数、可写实例字段或返回 `void` 的实例方法；未标记构造函数时使用未命名构造函数。默认 `factory` 每次解析创建新实例，`singleton` 在首次解析时创建单例。生成器为普通依赖生成 `registerAppDependencies()`，为 `@Scoped` 依赖生成 `registerAppDependenciesScope()`；后者应在页面子作用域中调用。

`@Injectable` 子类只需添加注解，无需为每个类单独生成文件或声明 `part`。默认扫描当前应用 package 的 `lib/`；可在应用根目录 `build.yaml` 的 `brick_di_generator|brick_di` `scan_paths` 选项中指定其他 package 相对目录。应用只在一个 public 模块配置类上标注一次 `@AppModule`，以避免重复生成入口。

## 页面作用域

`DependencyScope` 不依赖路由库。可将其用于 GoRouter 等路由页面的 builder 中；页面 Widget 移除时，子作用域及其资源会自动关闭：

```dart
final root = DependencyContainer()..registerAppDependencies();

DependencyScope.value(
  container: root,
  child: MaterialApp.router(
    routerConfig: router,
  ),
);
```

在页面 builder 中通过 `DependencyScope.of(context)` 获取父容器，并为当前页面创建子作用域：

```dart
DependencyScope(
  parent: DependencyScope.of(context),
  configure: (scope) => scope.registerAppDependenciesScope(),
  child: const UserPage(),
)
```

`DependencyScope.value` 只提供已有容器，不负责关闭它；根容器应由应用生命周期显式关闭。

## 验证

```sh
flutter test
flutter analyze
```
