import 'app_exception.dart';

/// 多状态页面使用的状态基类。
sealed class ViewState {
  /// 创建加载状态，可选提示语和进度值。
  const ViewState();

  /// 创建加载中状态。
  factory ViewState.loading([String? tip, double? progress]) =>
      Loading(tip: tip, progress: progress);

  /// 创建成功状态。
  factory ViewState.success() => const Success();

  /// 创建空数据状态，可选携带异常。
  factory ViewState.empty([AppException? e]) => Empty(e);

  /// 创建错误状态，可选携带异常。
  factory ViewState.error([AppException? e]) => Error(e);
}

/// 正在加载的页面状态。
class Loading extends ViewState {
  /// 加载提示文本。
  final String? tip;

  /// 可选的加载进度，范围通常为 `0.0` 到 `1.0`。
  final double? progress;

  /// 创建加载状态。
  const Loading({this.tip, this.progress});
}

/// 加载成功的页面状态。
class Success extends ViewState {
  /// 创建成功状态。
  const Success();
}

/// 加载成功但没有可展示数据的页面状态。
class Empty extends ViewState {
  /// 可选的异常或空状态说明。
  final AppException? e;

  /// 创建空数据状态。
  const Empty([this.e]);
}

/// 加载失败的页面状态。
class Error extends ViewState {
  /// 可选的失败原因。
  final AppException? e;

  /// 创建错误状态。
  const Error([this.e]);
}
