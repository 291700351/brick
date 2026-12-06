import 'package:cupertino_ui/cupertino_ui.dart';

/// 根据 [ViewModel] 状态显示加载、成功、空数据或错误内容的页面基类。
abstract class StatePage extends StatefulWidget {
  /// Scaffold 的背景色。
  final Color? backgroundColor;

  /// Scaffold 是否为键盘预留布局空间。
  final bool? resizeToAvoidBottomInset;

  /// 状态切换动画时长。
  final Duration? transitionDuration;

  /// 状态切换动画曲线。
  final Curve? transitionCurve;

  /// 自定义状态切换动画构建器。
  final AnimatedSwitcherTransitionBuilder? transitionBuilder;

  /// 创建多状态页面并配置可选 Scaffold 样式和状态动画。
  const StatePage({
    super.key,
    this.backgroundColor,
    this.resizeToAvoidBottomInset,
    this.transitionDuration,
    this.transitionCurve,
    this.transitionBuilder,
  });
}
