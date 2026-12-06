
// ========== 高度分类 ==========
/// 视窗高度
enum WindowHeightClass {
  compact,
  medium,
  expanded,
}

extension WindowHeightClassExt on WindowHeightClass {
  bool get isCompact => this == WindowHeightClass.compact;
  bool get isMedium => this == WindowHeightClass.medium;
  bool get isExpanded => this == WindowHeightClass.expanded;

  bool isAtLeast(WindowHeightClass target) {
    const order = [WindowHeightClass.compact, WindowHeightClass.medium, WindowHeightClass.expanded];
    return order.indexOf(this) >= order.indexOf(target);
  }
}

WindowHeightClass getHeightClass(double h) {
  if (h < 480) return WindowHeightClass.compact;
  if (h < 900) return WindowHeightClass.medium;
  return WindowHeightClass.expanded;
}