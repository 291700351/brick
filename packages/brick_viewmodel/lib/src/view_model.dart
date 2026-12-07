import 'package:material_ui/material_ui.dart';
import 'package:brick_foundation/brick_foundation.dart';

/// 为页面提供状态管理、生命周期钩子和安全的异步任务封装。
///
/// [launch] 会映射异步异常并更新 [state]；ViewModel 释放后，任务完成不会再
/// 修改状态。子类可以覆盖 [onRetry] 响应全局错误页面的重试操作。
class ViewModel extends ChangeNotifier {
  ViewState _state = ViewState.loading();
  bool _disposed = false;
  int _latestTaskId = 0;

  /// 当前页面状态。
  ViewState get state => _state;

  /// ViewModel 是否已释放。
  bool get isDisposed => _disposed;

  /// 当前是否处于加载状态。
  bool get isLoading => _state is Loading;

  /// 当前是否处于成功状态。
  bool get isSuccess => _state is Success;

  /// 当前是否处于空数据状态。
  bool get isEmpty => _state is Empty;

  /// 当前是否处于错误状态。
  bool get isError => _state is Error;

  /// 响应全局错误状态界面的重试操作，子类按需覆盖。
  void onRetry() {}

  /// 切换到加载状态，可选设置提示文本和进度。
  void loading([String? tip, double? progress]) {
    _updateState(ViewState.loading(tip, progress));
  }

  /// 切换到成功状态。
  void success() {
    _updateState(ViewState.success());
  }

  /// 切换到空数据状态，可选附带异常说明。
  void empty([AppException? e]) {
    _updateState(ViewState.empty(e));
  }

  /// 切换到错误状态，可选附带异常详情。
  void error([AppException? e]) {
    _updateState(ViewState.error(e));
  }

  /// 执行异步任务，并将异常映射为 [AppException] 写入页面状态。
  ///
  /// 默认先显示加载状态，任务成功后显示成功，失败后显示错误。并发任务中只有
  /// 最新启动的任务可以更新状态；底层任务不一定能取消，但 ViewModel 释放后会
  /// 忽略其完成结果。异常会被捕获并写入 [state]，不会重新抛出。
  ///
  /// 设置 [showLoading] 为 `false` 可保留当前状态直到任务完成。
  Future<void> launch(
    Future<void> Function() task, {
    bool showLoading = true,
  }) async {
    if (_disposed) return;

    final taskId = ++_latestTaskId;
    if (showLoading) loading();

    try {
      await task();
      if (_isCurrentTask(taskId)) success();
    } catch (exception, stackTrace) {
      if (_isCurrentTask(taskId)) {
        error(ExceptionMapper.map(exception, stackTrace));
      }
    }
  }

  /// 执行返回 [Result] 的异步任务，并同步更新页面状态。
  ///
  /// 成功、空数据和失败分别映射为 [Success]、[Empty] 和 [Error]；
  /// 任务抛出的异常仍会通过 [ExceptionMapper] 转换。
  Future<Result<T>?> launchResult<T>(
    Future<Result<T>> Function() task, {
    bool showLoading = true,
  }) async {
    if (_disposed) return null;

    final taskId = ++_latestTaskId;
    if (showLoading) loading();

    try {
      final result = await task();
      if (!_isCurrentTask(taskId)) return result;
      if (result.isFailed) {
        error(result.error);
      } else if (result.isEmpty) {
        empty(result.error);
      } else {
        success();
      }
      return result;
    } catch (exception, stackTrace) {
      final appException = ExceptionMapper.map(exception, stackTrace);
      if (_isCurrentTask(taskId)) error(appException);
      return Result.failRaw<T>(appException);
    }
  }

  /// 使尚未完成的异步任务失效，但不释放当前 ViewModel。
  ///
  /// 可用于筛选条件变化、重新拉取或返回上一页面前取消旧任务的状态更新。
  void cancelPendingTasks() {
    if (!_disposed) _latestTaskId++;
  }

  /// 页面首次绑定此 ViewModel 时调用的初始化钩子。
  void onInitState() {}

  /// ViewModel 释放时调用的清理钩子。
  void onDispose() {}

  void _updateState(ViewState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  bool _isCurrentTask(int taskId) => !_disposed && taskId == _latestTaskId;

  /// 释放 ViewModel，忽略尚未完成的任务结果并调用 [onDispose]。
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _latestTaskId++;
    try {
      onDispose();
    } finally {
      super.dispose();
    }
  }
}
