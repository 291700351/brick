# brick_ui

`brick_ui` 提供由 ViewModel 状态驱动的页面基类、状态切换布局和默认加载、空数据、错误控件。

默认状态控件支持简体中文和英语。通过 `MaterialApp` 的 `locale`、`supportedLocales` 和
`localizationsDelegates` 配置应用语言；可使用
`BrickLocalizations.localizationsDelegates` 和 `BrickLocalizations.supportedLocales` 快速配置。

## 安装

```yaml
dependencies:
  brick_ui:
    path: packages/brick_ui
```

## 多状态页面

`SimpleStatePage<VM>` 根据页面参数创建 ViewModel，并根据 ViewModel 状态显示对应内容。实现 `onBuildSuccess` 提供成功页面：

```dart
class ProfilePage extends SimpleStatePage<ProfileViewModel> {
  const ProfilePage({super.key})
      : super(vmBuilder: (_) => ProfileViewModel());

  @override
  Widget onBuildSuccess(BuildContext context, ProfileViewModel vm) {
    return ProfileView(data: vm.profile);
  }
}
```

页面默认负责创建、初始化和释放自己的 ViewModel。也可传入 `ViewModelStore` 和可选 `viewModelKey`，将 ViewModel 生命周期委托给外部作用域。使用 store 时，由 store 的所有者负责调用 `clear()`。

可覆盖 `onBuildAppBar`、`onBuildScaffold`、`onBuildLoading`、`onBuildEmpty` 和 `onBuildError` 自定义页面结构与状态控件。页面自定义状态优先于全局默认控件。

按钮中的异步点击方法可使用 `context.runAsync`，避免等待后直接使用已卸载的 `BuildContext`：

```dart
ElevatedButton(
  onPressed: () => context.runAsync(
    () => vm.submit(),
    onSuccess: (context, value) {
      Navigator.of(context).pop();
    },
    onError: (context, error, stackTrace) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    },
  ),
)
```

## 全局默认状态控件

`DefaultStateWidgets.configure` 可配置全局加载、空数据及错误控件。`Brick.initialize` 也提供对应的构建器参数。错误构建器可收到当前页面的 ViewModel，并绑定 `vm.onRetry`；ViewModel 子类需自行实现重试逻辑。

`StatelessLayout` 适用于外部持有 `ViewState` 的无状态布局，不会持有 ViewModel，因此默认错误界面没有页面级重试操作。

## 验证

```sh
flutter test
flutter analyze
```
