import 'package:brick_ui/src/window_size_class/window_height_class.dart';
import 'package:brick_ui/src/window_size_class/window_width_class.dart';
import 'package:material_ui/material_ui.dart';

class WindowSizeInfo {
  final WindowWidthClass widthClass;
  final WindowHeightClass heightClass;

  const WindowSizeInfo({required this.widthClass, required this.heightClass});

  factory WindowSizeInfo.of(BuildContext context) {
    var mq = MediaQuery.of(context);
    return WindowSizeInfo(
      widthClass: getWidthClass(mq.size.width),
      heightClass: getHeightClass(mq.size.height),
    );
  }
}

class WindowSizeClassBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, WindowSizeInfo info) builder;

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
