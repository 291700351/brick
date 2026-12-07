import 'package:material_ui/material_ui.dart';

/// BuildContext 异步操作的安全执行扩展。
extension BrickAsyncContext on BuildContext {
  /// 执行异步操作；等待完成后仅在当前 Widget 仍挂载时执行回调。
  ///
  /// 可用于按钮点击、导航和提示。回调中使用 [BuildContext] 时无需再次调用
  /// `mounted`，但回调仍应只执行同步或不依赖页面生命周期的操作。
  Future<T?> runAsync<T>(
    Future<T> Function() action, {
    void Function(BuildContext context, T value)? onSuccess,
    void Function(BuildContext context, Object error, StackTrace stackTrace)?
    onError,
  }) async {
    try {
      final value = await action();
      if (!mounted) return null;
      onSuccess?.call(this, value);
      return value;
    } catch (error, stackTrace) {
      if (!mounted) return null;
      if (onError != null) {
        onError(this, error, stackTrace);
        return null;
      }
      rethrow;
    }
  }
}
