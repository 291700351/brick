# brick_di_generator

`brick_di_generator` 为 `brick_di` 提供基于 `build_runner` 的代码生成扩展。它不依赖 GoRouter，也不需要在运行时反射。

## 配置

应用需依赖 `brick_di`，并添加生成器和 `build_runner`：

```yaml
dependencies:
  brick_di:
    path: packages/brick_di

dev_dependencies:
  brick_di_generator:
    path: packages/brick_di_generator
  build_runner: ^2.16.0
```

## 声明模块与依赖

使用唯一的 `@AppModule` 标记生成入口。默认扫描应用 package 的 `lib/`
目录；可配置扫描一个或多个 package 相对目录。业务类型可分散在扫描目录中的 Dart 文件：

将入口保存为 `lib/app_module.dart`，以生成 `lib/app_module.brick_di.dart`：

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
class PageController {
  PageController(this.repository);

  final UserRepository repository;
}
```

运行生成：

```sh
dart run build_runner build
```

生成器只在模块入口生成 `app_module.brick_di.dart` 一份独立文件。导入该文件后，扩展提供 `registerAppDependencies()` 和 `registerAppDependenciesScope()`。前者注册普通工厂/单例；后者只注册 `@Scoped` 类型。单例为延迟创建，工厂每次解析创建新对象。

```dart
import 'app_module.brick_di.dart';

final root = DependencyContainer()..registerAppDependencies();
final pageScope = root.createScope()..registerAppDependenciesScope();
final controller = pageScope.get<PageController>();
await root.close();
```

`@Inject` 支持构造函数、可写实例字段和返回 `void` 的实例方法。未标记构造函数时使用未命名构造函数。生成器会在构建期报告抽象类、泛型类、不支持的成员及无有效构造函数等配置错误。

依赖类只需标注 `@Injectable` / `@Scoped`，不需要为每个类单独生成文件、添加 `part` 或在 `AppModule` 文件中 import 子类。每个应用 package 只应存在一个 `@AppModule`。

通过应用根目录的 `build.yaml` 配置扫描目录。目录路径相对于 package 根目录；默认值为 `lib`：

```yaml
targets:
  $default:
    builders:
      brick_di_generator|brick_di:
        options:
          scan_paths:
            - lib/services
            - lib/features
```

配置后重新运行 `dart run build_runner build`。只有所选目录内的源文件会参与注解扫描，已生成的 `.g.dart`、`.freezed.dart` 和 `.brick_di.dart` 文件会被忽略。

## 页面作用域

`brick_di` 中的 `DependencyScope` Widget 可在任意路由页面 builder 中创建子容器，并在页面 Widget 移除时关闭该容器。根容器通过 `DependencyScope.value` 提供给应用子树，并由应用自身负责关闭。

```dart
DependencyScope(
  parent: DependencyScope.of(context),
  configure: (scope) => scope.registerAppDependenciesScope(),
  child: const UserPage(),
)
```

此能力遵循 Widget 生命周期，不引用或引入 GoRouter；使用者可自行将其放入 GoRouter 页面 builder。

## 验证

```sh
dart test
dart analyze
```
