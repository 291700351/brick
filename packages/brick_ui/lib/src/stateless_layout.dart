import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:brick_foundation/brick_foundation.dart';

import 'default_state_widgets.dart';

/// 根据外部传入的状态渲染内容的无状态布局。
///
/// 此组件不持有或管理 ViewModel，因此默认错误状态不提供页面级重试。
abstract class StatelessLayout extends StatelessWidget {
  final ViewState _state;
  final Duration? _transitionDuration;
  final Curve? _transitionCurve;
  final AnimatedSwitcherTransitionBuilder? _transitionBuilder;

  /// 创建状态布局，并可配置状态切换动画。
  const StatelessLayout({
    super.key,
    required this._state,
    this._transitionDuration,
    this._transitionCurve,
    this._transitionBuilder,
  });

  /// 根据当前状态执行切换动画并构建对应内容。
  @override
  Widget build(BuildContext context) {
    Widget child = _buildChild(context, _state);
    final dur = _transitionDuration ?? const Duration(milliseconds: 180);
    final curve = _transitionCurve ?? Curves.easeInOut;
    return AnimatedSwitcher(
      duration: dur,
      switchInCurve: curve,
      switchOutCurve: curve,
      key: ValueKey(_state),
      transitionBuilder:
          _transitionBuilder ??
          (Widget child, Animation<double> animation) {
            // 默认：淡入淡出
            return FadeTransition(opacity: animation, child: child);
          },
      child: child,
    );
  }

  Widget _buildChild(BuildContext context, ViewState state) {
    return switch (state) {
      Loading(tip: final tip, progress: final progress) =>
        onBuildLoading(context, tip, progress) ??
            DefaultStateWidgets.loading(context, tip: tip, progress: progress),
      Success() => onBuildSuccess(context),
      Empty(e: final e) =>
        onBuildEmpty(context, e) ?? DefaultStateWidgets.empty(context, e: e),
      Error(e: final e) =>
        onBuildError(context, e) ?? DefaultStateWidgets.error(context, e: e),
    };
  }

  /// 自定义加载状态；返回 `null` 时使用全局默认控件。
  Widget? onBuildLoading(
    BuildContext context, [
    String? tip,
    double? progress,
  ]) => null;

  /// 自定义空状态；返回 `null` 时使用全局默认控件。
  Widget? onBuildEmpty(BuildContext context, [AppException? e]) => null;

  /// 自定义错误状态；返回 `null` 时使用全局默认控件。
  Widget? onBuildError(BuildContext context, [AppException? e]) => null;

  /// 构建加载成功时的内容。
  Widget onBuildSuccess(BuildContext context);
}
