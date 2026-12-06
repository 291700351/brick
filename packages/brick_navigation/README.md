# brick_navigation

`brick_navigation` 基于 GoRouter 提供对象式路由定义。将路径和参数映射集中在路由对象中，页面跳转时无需重复输入字符串路径。

## 安装

```yaml
dependencies:
  brick_navigation:
    path: packages/brick_navigation
```

## 定义路由

```dart
final homeRoute = BrickRoute.noArgs(
  path: '/',
  builder: (context, state) => const HomePage(),
);

final userRoute = BrickRoute.withArgs<({String id})>(
  path: '/users/:id',
  pathParameters: (args) => {'id': args.id},
  builder: (context, state) =>
      UserPage(id: state.pathParameters['id']!),
);

BrickRouter.initialize(routes: [homeRoute, userRoute]);
MaterialApp.router(routerConfig: BrickRouter.router);
```

需要访问其他 GoRouter 配置时，可使用 `BrickRouter.initialize` 的初始地址、重定向回调和 Navigator observer 参数。根 package 也支持在 `Brick.initialize` 中一并初始化路由。

## 页面导航

```dart
homeRoute.go();
userRoute.push((id: '42'));
userRoute.replace((id: '7'));
BrickRouter.pop();
```

无参数路由和类型化路由都提供 `go`、`push` 和 `replace` 方法。`push` 可接收目标页面通过 `pop(result)` 返回的结果。应用结束或不再使用路由器时调用 `BrickRouter.dispose()`。

## 验证

```sh
flutter test
flutter analyze
```
