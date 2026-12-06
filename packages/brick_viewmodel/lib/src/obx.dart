
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'rx_tracker.dart';

/// 自动收集构建函数读取的 [Rx] 依赖，并在依赖变化时重新构建。
class Obx extends StatefulWidget {
  /// 根据当前响应式数据生成子组件。
  final Widget Function() builder;

  /// 是否在调试控制台输出收集到的依赖数量。
  final bool debugLog;

  /// 创建响应式组件。
  const Obx(this.builder, {super.key, this.debugLog = kDebugMode});

  /// 创建管理依赖监听的状态对象。
  @override
  State<Obx> createState() => _ObxState();
}

class _ObxState extends State<Obx> {
  final List<Listenable> _deps = [];

  void _removeAllListener() {
    for (final dep in _deps) {
      dep.removeListener(_onChange);
    }
    _deps.clear();
  }

  void _syncDeps(List<Listenable> currentDeps) {
    final toRemove = _deps.where((dep) => !currentDeps.contains(dep)).toList();
    for (final dep in toRemove) {
      dep.removeListener(_onChange);
    }

    final toAdd = currentDeps.where((dep) => !_deps.contains(dep)).toList();
    for (final dep in toAdd) {
      dep.addListener(_onChange);
    }

    _deps
      ..clear()
      ..addAll(currentDeps);
  }

  void _onChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentDeps = <Listenable>[];
    RxTracker.instance.startCollect(currentDeps);
    late Widget child;
    try {
      child = widget.builder();
    } finally {
      RxTracker.instance.endCollect();
    }

    _syncDeps(currentDeps);

    if (widget.debugLog) {
      debugPrint("[Obx] collected ${_deps.length} dependencies");
    }

    return child;
  }

  @override
  void dispose() {
    _removeAllListener();
    super.dispose();
  }
}
