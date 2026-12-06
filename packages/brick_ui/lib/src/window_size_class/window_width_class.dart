// ========== 宽度分类 ==========
enum WindowWidthClass {
  compact,
  medium,
  expanded,

}

extension WindowWidthClassExt on WindowWidthClass {
  bool get isCompact => this == WindowWidthClass.compact;

  bool get isMedium => this == WindowWidthClass.medium;

  bool get isExpanded => this == WindowWidthClass.expanded;

  bool isAtLeast(WindowWidthClass target) {
    const order = [
      WindowWidthClass.compact,
      WindowWidthClass.medium,
      WindowWidthClass.expanded
    ];
    return order.indexOf(this) >= order.indexOf(target);
  }
}

WindowWidthClass getWidthClass(double w) {
  if (w < 600) return WindowWidthClass.compact;
  if (w < 840) return WindowWidthClass.medium;
  return WindowWidthClass.expanded;
}