# brick_http

`brick_http` 提供基于 Dio 的链式配置构建器和默认 HTTP 客户端管理器。

## 安装

```yaml
dependencies:
  brick_http:
    path: packages/brick_http
```

## 全局客户端

通过 `HttpBuilder` 配置基础 URL、超时、请求头、拦截器、响应类型和重定向行为，再调用 `HttpHelper.init` 初始化默认客户端：

```dart
HttpHelper.init(
  HttpBuilder()
    ..baseUrl('https://api.example.com')
    ..connectTimeout(const Duration(seconds: 10))
    ..addInterceptor(MyInterceptor()),
);

final dio = HttpHelper.dio;
```

在根 package 中也可以通过 `Brick.initialize(httpBuilder: ...)` 完成初始化。未初始化时读取 `HttpHelper.dio` 或 `defaultBuilder` 会抛出 `StateError`。

## 独立配置

```dart
final uploadDio = HttpHelper.newDio(
  (builder) => builder
    ..baseUrl('https://upload.example.com')
    ..responseType(ResponseType.bytes),
);
```

`newDio` 会复制默认配置，不会修改全局客户端。`HttpHelper.dispose()` 会关闭并清除默认 Dio 实例。

`HttpBuilder.ignoreSsl(true)` 会接受无效 TLS 证书，仅可用于受控开发环境；生产环境应保持关闭。代理地址使用 `host:port` 格式。

## 验证

```sh
flutter test
flutter analyze
```
