import 'package:material_ui/material_ui.dart';
import 'package:brick_foundation/brick_foundation.dart';
import 'package:brick_viewmodel/brick_viewmodel.dart';

import 'default_state_widgets.dart';
import 'state_page.dart';

/// 管理 [StatePage] 的 ViewModel 生命周期并依据页面状态构建界面。
abstract class StatePageState<P extends StatePage, VM extends ViewModel>
    extends State<P> {
  /// 页面绑定的 ViewModel 实例。
  late final VM vm;
  late final bool _ownsViewModel;

  /// 初始化并创建或获取 ViewModel。
  @override
  void initState() {
    super.initState();
    _ownsViewModel = ownsViewModel;
    vm = onCreateViewModel();
    if (_ownsViewModel) vm.onInitState();
  }

  /// 释放此页面拥有的 ViewModel。
  @override
  void dispose() {
    if (_ownsViewModel) vm.dispose();
    super.dispose();
  }

  /// 根据 ViewModel 状态构建页面和状态切换动画。
  @override
  Widget build(BuildContext context) {
    var appBar = onBuildAppBar(context);
    var body = ListenableBuilder(
      listenable: vm,
      builder: (ctx, child) => _buildContent(context),
    );

    return onBuildScaffold(context, appBar, body) ??
        Scaffold(
          appBar: appBar,
          backgroundColor: widget.backgroundColor,
          resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
          body: body,
        );
  }

  //==Desc:=================================================================

  Widget _buildContent(BuildContext context) {
    Widget child = _buildChild(context, vm.state);
    final dur = widget.transitionDuration ?? const Duration(milliseconds: 180);
    final curve = widget.transitionCurve ?? Curves.easeInOut;
    return AnimatedSwitcher(
      duration: dur,
      switchInCurve: curve,
      switchOutCurve: curve,
      // key: ValueKey(vm.state),
      transitionBuilder:
          widget.transitionBuilder ??
          (Widget child, Animation<double> animation) {
            // 默认：淡入淡出
            return FadeTransition(opacity: animation, child: child);
          },
      child: child,
    );
  }

  Widget _buildChild(BuildContext context, ViewState state) {
    return switch (state) {
      Loading(tip: final tip, progress: final progress) => Container(
        key: const ValueKey("loading"),
        child:
            onBuildLoading(context, tip: tip, progress: progress) ??
            DefaultStateWidgets.loading(
              context,
              vm: vm,
              tip: tip,
              progress: progress,
            ),
      ),
      Success() => Container(
        key: const ValueKey("success"),
        child: onBuildSuccess(context),
      ),
      Empty(e: final e) => Container(
        key: const ValueKey("empty"),
        child:
            onBuildEmpty(context, e: e) ??
            DefaultStateWidgets.empty(context, vm: vm, e: e),
      ),
      Error(e: final e) => Container(
        key: const ValueKey("error"),
        child:
            onBuildError(context, e: e) ??
            DefaultStateWidgets.error(context, vm: vm, e: e),
      ),
    };
  }

  /// 自定义 Scaffold；返回 `null` 时使用默认 Scaffold。
  Scaffold? onBuildScaffold(
    BuildContext context,
    PreferredSizeWidget? appBar,
    Widget body,
  ) => null;

  /// 自定义加载状态；返回 `null` 时显示全局默认控件。
  Widget? onBuildLoading(
    BuildContext context, {
    String? tip,
    double? progress,
  }) => null;

  /// 自定义 AppBar；返回 `null` 时不显示 AppBar。
  PreferredSizeWidget? onBuildAppBar(BuildContext context) => null;

  /// 自定义空状态；返回 `null` 时显示全局默认控件。
  Widget? onBuildEmpty(BuildContext context, {AppException? e}) => null;

  /// 自定义错误状态；返回 `null` 时显示全局默认控件。
  Widget? onBuildError(BuildContext context, {AppException? e}) => null;

  /// 创建页面绑定的 ViewModel。
  VM onCreateViewModel();

  /// 此 State 是否负责初始化和释放 ViewModel。
  bool get ownsViewModel => true;

  /// 构建加载成功时的页面主体。
  Widget onBuildSuccess(BuildContext context);
}
