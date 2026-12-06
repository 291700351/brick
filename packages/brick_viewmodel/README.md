# brick_viewmodel

`brick_viewmodel` 提供 ViewModel 状态与生命周期、异步任务封装，以及基于 `Listenable` 的响应式数据和组件。

## 安装

```yaml
dependencies:
  brick_viewmodel:
    path: packages/brick_viewmodel
```

## ViewModel 与异步任务

继承 `ViewModel` 管理页面的加载、成功、空数据和错误状态。`launch` 会捕获异步任务异常并通过 `ExceptionMapper` 转换为 `AppException`：

```dart
class ProfileViewModel extends ViewModel {
  @override
  void onRetry() => launch(load);

  Future<void> load() async {
    // 请求资料并保存页面数据。
  }
}

final vm = ProfileViewModel();
await vm.launch(vm.load);
```

失败会写入 `vm.state`，不会重新抛出。并发任务仅允许最新启动的任务更新状态。ViewModel 释放后，未完成任务的结果会被忽略；任务本身不一定能被强制取消。页面级重试由子类覆盖 `onRetry()` 实现。

## ViewModelStore

默认页面可拥有自己的 ViewModel。要在页面 State 重建时继续复用实例，可在页面之外保存 store：

```dart
final store = ViewModelStore();
final vm = store.getOrCreate('profile', ProfileViewModel.new);

// 所属 UI 作用域结束时：
store.clear();
```

相同 key 会返回同一个实例；key 已被其他类型占用时会抛出 `StateError`。可通过 `remove(key)` 单独释放实例。store 的生命周期由创建它的 UI 作用域负责。

## 响应式数据

```dart
final count = obs(0);
final names = RxList<String>();

Obx(() => Text('数量：${count.value}'));
```

`Obx` 会收集构建期间读取的 `Rx`，值改变时自动重建。`RxList` 使用不可变列表，并通过 `add`、`remove`、`removeAt` 和 `clear` 修改数据并通知监听者。

## 验证

```sh
flutter test
flutter analyze
```
