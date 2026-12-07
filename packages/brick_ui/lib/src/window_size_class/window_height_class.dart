// ========== 高度分类 ==========
/// 视窗高度
/// 窗口高度分类。
enum WindowHeightClass {
  /// 紧凑高度。
  compact,

  /// 中等高度。
  medium,

  /// 展开高度。
  expanded,
}

/// 窗口高度分类的便捷判断方法。
extension WindowHeightClassExt on WindowHeightClass {
  /// 是否为紧凑高度。
  bool get isCompact => this == WindowHeightClass.compact;

  /// 是否为中等高度。
  bool get isMedium => this == WindowHeightClass.medium;

  /// 是否为展开高度。
  bool get isExpanded => this == WindowHeightClass.expanded;

  /// 当前高度是否至少达到 [target]。
  bool isAtLeast(WindowHeightClass target) {
    const order = [
      WindowHeightClass.compact,
      WindowHeightClass.medium,
      WindowHeightClass.expanded,
    ];
    return order.indexOf(this) >= order.indexOf(target);
  }
}

/// 根据像素高度获取窗口高度分类。
WindowHeightClass getHeightClass(double h) {
  if (h < 480) return WindowHeightClass.compact;
  if (h < 900) return WindowHeightClass.medium;
  return WindowHeightClass.expanded;
}
