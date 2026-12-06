import 'package:material_ui/material_ui.dart';
import 'package:brick_foundation/brick_foundation.dart' show AppException;
import 'package:brick_viewmodel/brick_viewmodel.dart';

import 'state_page.dart';
import 'state_page_state.dart';

/// 基于 [ViewModel] 自动构建多状态页面的便捷基类。
///
/// 页面默认持有并释放自己创建的 ViewModel；传入 [viewModelStore] 后由 store
/// 管理其生命周期。
abstract class SimpleStatePage<VM extends ViewModel> extends StatePage {
  /// 传递给 [vmBuilder] 的可选页面参数。
  final Object? arguments;

  /// 根据页面参数创建 ViewModel 的函数。
  final VM Function(Object? args) vmBuilder;

  /// 可选的 ViewModel 生命周期管理器。
  final ViewModelStore? viewModelStore;

  /// 在 store 中标识此 ViewModel 的键。
  final Object? viewModelKey;

  /// 创建多状态页面。
  const SimpleStatePage({
    super.key,
    this.arguments,
    required this.vmBuilder,
    this.viewModelStore,
    this.viewModelKey,
    super.backgroundColor,
    super.resizeToAvoidBottomInset,
    super.transitionDuration,
    super.transitionCurve,
    super.transitionBuilder,
  });

  /// 创建页面状态对象。
  @override
  State<SimpleStatePage<VM>> createState() => _SimpleStatePageState<VM>();

  /// 自定义 Scaffold；返回 `null` 使用默认 Scaffold。
  Scaffold? onBuildScaffold(
    BuildContext context,
    VM vm,
    PreferredSizeWidget? appBar,
    Widget body,
  ) => null;

  /// 自定义 AppBar；返回 `null` 表示不显示 AppBar。
  PreferredSizeWidget? onBuildAppBar(BuildContext context, VM vm) => null;

  /// 自定义加载状态；返回 `null` 使用全局默认控件。
  Widget? onBuildLoading(
    BuildContext context,
    VM vm, {
    String? tip,
    double? progress,
  }) => null;

  /// 自定义空状态；返回 `null` 使用全局默认控件。
  Widget? onBuildEmpty(BuildContext context, VM vm, {AppException? e}) => null;

  /// 自定义错误状态；返回 `null` 使用全局默认控件。
  Widget? onBuildError(BuildContext context, VM vm, {AppException? e}) => null;

  /// 构建成功状态下的页面内容。
  Widget onBuildSuccess(BuildContext context, VM vm);
}

class _SimpleStatePageState<VM extends ViewModel>
    extends StatePageState<SimpleStatePage<VM>, VM> {
  @override
  VM onCreateViewModel() {
    final store = widget.viewModelStore;
    if (store == null) return widget.vmBuilder(widget.arguments);
    return store.getOrCreate(
      widget.viewModelKey ?? widget.runtimeType,
      () => widget.vmBuilder(widget.arguments),
    );
  }

  @override
  bool get ownsViewModel => widget.viewModelStore == null;

  @override
  Scaffold? onBuildScaffold(
    BuildContext context,
    PreferredSizeWidget? appBar,
    Widget body,
  ) => widget.onBuildScaffold(context, vm, appBar, body);

  @override
  PreferredSizeWidget? onBuildAppBar(BuildContext context) =>
      widget.onBuildAppBar(context, vm);

  @override
  Widget? onBuildLoading(
    BuildContext context, {
    String? tip,
    double? progress,
  }) => widget.onBuildLoading(context, vm, tip: tip, progress: progress);

  @override
  Widget? onBuildEmpty(BuildContext context, {AppException? e}) =>
      widget.onBuildEmpty(context, vm, e: e);

  @override
  Widget? onBuildError(BuildContext context, {AppException? e}) =>
      widget.onBuildError(context, vm, e: e);

  @override
  Widget onBuildSuccess(BuildContext context) =>
      widget.onBuildSuccess(context, vm);
}
