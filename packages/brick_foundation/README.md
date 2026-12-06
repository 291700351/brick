# brick_foundation

`brick_foundation` 提供 Brick 各功能共用的数据结果、异常、错误码和页面状态类型，不包含 UI 组件或具体网络、数据库实现。

## 安装

```yaml
dependencies:
  brick_foundation:
    path: packages/brick_foundation
```

此仓库中的 package 目前通过本地路径依赖相互引用，暂不支持直接发布到 pub.dev。

## 主要 API

- `Result<T>`：用 `successValue`、`success`、`fail`、`failRaw`、`empty` 和 `loading` 创建结果，并通过 `isSuccess`、`isEmpty`、`isLoading`、`isFailed` 等属性检查状态。
- `AppException`：统一携带错误码、提示信息和原始异常。
- `ExceptionMapper.map`：将常见 Dart、Flutter 和 Dio 异常转换为 `AppException`。
- `ApiResponse<T>`：表示使用 `0` 作为成功码的后端响应，并可转换为 `Result<T>`。
- `ViewState`：提供加载、成功、空数据和错误页面状态。
- `ErrCode`：提供 Brick 内置错误码常量。

```dart
final result = Result<String>.successValue('ready');
result.onSuccess((value) => print(value));

final error = ExceptionMapper.map(
  StateError('invalid state'),
  StackTrace.current,
);
```

`Result<T>` 的 `data` 可为空；需要区分空数据与失败时应检查状态或调用对应的回调，不要仅根据 `data == null` 判断操作是否失败。

## 验证

```sh
flutter test
flutter analyze
```
