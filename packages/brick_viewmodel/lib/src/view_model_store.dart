import 'view_model.dart';

/// 管理一个 UI 作用域内的 ViewModel，并在作用域结束时统一释放。
///
/// 可将 store 放在页面 State 之外，以便 State 重建时继续复用 ViewModel。
/// 管理作用域永久结束时调用 [clear]。
class ViewModelStore {
  final Map<Object, ViewModel> _viewModels = {};

  /// 当前 store 中 ViewModel 的数量。
  int get length => _viewModels.length;

  /// 返回 [key] 对应的 ViewModel；不存在时通过 [create] 创建并初始化。
  ///
  /// 如果该键已被其他 ViewModel 类型占用，会抛出 [StateError]。
  T getOrCreate<T extends ViewModel>(Object key, T Function() create) {
    final existing = _viewModels[key];
    if (existing != null) {
      if (existing is T) return existing;
      throw StateError(
        'ViewModelStore key "$key" is already used by '
        '${existing.runtimeType}, not $T.',
      );
    }

    final viewModel = create();
    _viewModels[key] = viewModel;
    try {
      viewModel.onInitState();
    } catch (_) {
      _viewModels.remove(key);
      viewModel.dispose();
      rethrow;
    }
    return viewModel;
  }

  /// 移除并释放 [key] 对应的 ViewModel。
  ///
  /// 返回是否找到并移除了对应实例。
  bool remove(Object key) {
    final viewModel = _viewModels.remove(key);
    if (viewModel == null) return false;
    viewModel.dispose();
    return true;
  }

  /// 释放 store 中的所有 ViewModel 并清空 store。
  void clear() {
    final viewModels = _viewModels.values.toList(growable: false);
    _viewModels.clear();
    for (final viewModel in viewModels) {
      viewModel.dispose();
    }
  }
}
