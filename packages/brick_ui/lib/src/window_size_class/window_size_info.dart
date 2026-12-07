import 'package:brick_ui/src/window_size_class/window_height_class.dart';
import 'package:brick_ui/src/window_size_class/window_width_class.dart';
import 'package:material_ui/material_ui.dart';

/// 当前构建上下文对应的窗口宽高分类。
class WindowSizeInfo {
  /// 窗口宽度分类。
  final WindowWidthClass widthClass;

  /// 窗口高度分类。
  final WindowHeightClass heightClass;

  /// 创建窗口尺寸分类。
  const WindowSizeInfo({required this.widthClass, required this.heightClass});

  /// 从 [BuildContext] 的 `MediaQuery` 读取窗口尺寸。
  factory WindowSizeInfo.of(BuildContext context) {
    var mq = MediaQuery.of(context);
    return WindowSizeInfo(
      widthClass: getWidthClass(mq.size.width),
      heightClass: getHeightClass(mq.size.height),
    );
  }
}

/// 根据布局约束将子组件切换到对应窗口尺寸。
class WindowSizeClassBuilder extends StatelessWidget {
  /// 根据窗口尺寸构建组件。
  final Widget Function(BuildContext context, WindowSizeInfo info) builder;

  /// 创建窗口尺寸构建组件。
  const WindowSizeClassBuilder(this.builder, {super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final info = WindowSizeInfo(
          widthClass: getWidthClass(w),
          heightClass: getHeightClass(h),
        );
        return builder(ctx, info);
      },
    );
  }
}
