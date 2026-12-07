// ========== 宽度分类 ==========
/// 窗口宽度分类。
enum WindowWidthClass {
  /// 紧凑宽度。
  compact,

  /// 中等宽度。
  medium,

  /// 展开宽度。
  expanded,
}

/// 窗口宽度分类的便捷判断方法。
extension WindowWidthClassExt on WindowWidthClass {
  /// 是否为紧凑宽度。
  bool get isCompact => this == WindowWidthClass.compact;

  /// 是否为中等宽度。
  bool get isMedium => this == WindowWidthClass.medium;

  /// 是否为展开宽度。
  bool get isExpanded => this == WindowWidthClass.expanded;

  /// 当前宽度是否至少达到 [target]。
  bool isAtLeast(WindowWidthClass target) {
    const order = [
      WindowWidthClass.compact,
      WindowWidthClass.medium,
      WindowWidthClass.expanded,
    ];
    return order.indexOf(this) >= order.indexOf(target);
  }
}

/// 根据像素宽度获取窗口宽度分类。
WindowWidthClass getWidthClass(double w) {
  if (w < 600) return WindowWidthClass.compact;
  if (w < 840) return WindowWidthClass.medium;
  return WindowWidthClass.expanded;
}
