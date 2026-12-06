import 'package:brick_foundation/brick_foundation.dart'
    show AppException, BrickLocalizations, BrickMessage;
import 'package:brick_viewmodel/brick_viewmodel.dart' show ViewModel;
import 'package:material_ui/material_ui.dart';

/// 构建全局默认加载控件的函数类型。
typedef BrickLoadingBuilder = Widget Function(
  BuildContext context, {
  ViewModel? vm,
  String? tip,
  double? progress,
});

/// 构建全局默认空状态或错误状态控件的函数类型。
typedef BrickExceptionBuilder = Widget Function(
  BuildContext context, {
  ViewModel? vm,
  AppException? e,
});

/// 多状态页面共用的默认加载、空数据和错误控件。
class DefaultStateWidgets {
  /// 禁止直接创建实例。
  DefaultStateWidgets._();

  static BrickLoadingBuilder? _loadingBuilder;
  static BrickExceptionBuilder? _emptyBuilder;
  static BrickExceptionBuilder? _errorBuilder;

  /// 设置全局默认状态控件的构建函数。
  ///
  /// 未提供某个 builder 时会使用内置实现。错误和空状态 builder 会收到当前
  /// 页面绑定的 [ViewModel]（若有），可据此实现页面级重试。
  static void configure({
    BrickLoadingBuilder? loadingBuilder,
    BrickExceptionBuilder? emptyBuilder,
    BrickExceptionBuilder? errorBuilder,
  }) {
    _loadingBuilder = loadingBuilder;
    _emptyBuilder = emptyBuilder;
    _errorBuilder = errorBuilder;
  }

  /// 构建加载控件，可自定义提示文本和进度。
  static Widget loading(
    BuildContext context, {
    ViewModel? vm,
    String? tip,
    double? progress,
  }) {
    final builder = _loadingBuilder;
    if (builder != null) {
      return builder(context, vm: vm, tip: tip, progress: progress);
    }

    final normalizedProgress = progress?.clamp(0.0, 1.0).toDouble();
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (normalizedProgress == null)
            const CircularProgressIndicator()
          else
            SizedBox(
              width: 180,
              child: LinearProgressIndicator(value: normalizedProgress),
            ),
          const SizedBox(height: 12),
          Text(
            tip ?? BrickLocalizations.of(context).text(BrickMessage.loading),
          ),
        ],
      ),
    );
  }

  /// 构建空数据控件。
  static Widget empty(BuildContext context, {ViewModel? vm, AppException? e}) {
    final builder = _emptyBuilder;
    if (builder != null) return builder(context, vm: vm, e: e);

    return _StateMessage(
      icon: Icons.inbox_outlined,
      message: BrickLocalizations.of(context).text(BrickMessage.empty),
    );
  }

  /// 构建错误控件；默认实现会使用 [vm] 的 [ViewModel.onRetry]。
  static Widget error(BuildContext context, {ViewModel? vm, AppException? e}) {
    final builder = _errorBuilder;
    if (builder != null) return builder(context, vm: vm, e: e);

    final errorMessage = e?.messageFor(Localizations.localeOf(context));
    return _StateMessage(
      icon: Icons.error_outline,
      message: errorMessage?.isNotEmpty == true
          ? errorMessage!
          : BrickLocalizations.of(context).text(BrickMessage.loadFailed),
      onRetry: vm?.onRetry,
    );
  }
}

class _StateMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  const _StateMessage({
    required this.icon,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: color),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: color)),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(
                BrickLocalizations.of(context).text(BrickMessage.retry),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
