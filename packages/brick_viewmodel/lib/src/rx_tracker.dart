import 'package:material_ui/material_ui.dart';

/// 在 Obx 构建过程中收集响应式对象依赖的内部协调器。
class RxTracker {
  /// 全局依赖收集器实例。
  static final RxTracker instance = RxTracker._();

  /// 创建依赖收集器。
  RxTracker._();

  final List<List<Listenable>> _stack = [];

  /// 当前所有嵌套依赖收集上下文。
  List<List<Listenable>> get stack => _stack;

  /// 当前是否有依赖收集上下文。
  bool get isCollecting => _stack.isNotEmpty;

  /// 开始收集 [deps] 中的依赖。
  void startCollect(List<Listenable> deps) {
    _stack.add(deps);
  }

  /// 结束当前依赖收集上下文。
  void endCollect() {
    if (_stack.isNotEmpty) {
      _stack.removeLast();
    }
  }

  /// 若正在收集依赖，则登记 [rx]。
  void track(Listenable rx) {
    if (isCollecting && !_stack.last.contains(rx)) {
      _stack.last.add(rx);
    }
  }
}
