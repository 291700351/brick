import 'app_exception.dart';

/// 支持转换为 [AppException] 的响应对象。
abstract interface class ResultResponse<T> {
  /// 响应数据。
  T? get data;

  /// 将响应转换为统一异常。
  AppException toException();
}

/// 统一数据返回状态模型。
///
/// 除了成功/失败之外，还显式支持 `empty`、`loading` 等状态，方便页面和
/// ViewModel 建模，而不必仅靠 `data == null` 或 `error == null` 进行隐式判断。
enum ResultStatus {
  /// 操作正在进行。
  loading,

  /// 操作成功。
  success,

  /// 操作成功但没有可展示的数据。
  empty,

  /// 操作失败。
  failure,
}

/// 封装操作结果、数据、异常及显式状态。
class Result<T> {
  /// 操作返回的数据；失败或无数据时可能为空。
  final T? data;

  /// 操作失败时携带的统一异常。
  final AppException? error;

  /// 当前操作状态。
  final ResultStatus status;

  /// 创建不可变结果；请优先使用下方具名工厂方法。
  const Result._({this.data, this.error, this.status = ResultStatus.success});

  /// 操作是否成功。
  bool get isSuccess => status == ResultStatus.success;

  /// 操作是否处于空数据状态。
  bool get isEmpty => status == ResultStatus.empty;

  /// 操作是否正在加载。
  bool get isLoading => status == ResultStatus.loading;

  /// 操作是否失败或携带异常。
  bool get isFailed => status == ResultStatus.failure || error != null;

  /// [isFailed] 的别名。
  bool get isFailure => isFailed;

  /// 结果是否包含非空数据。
  bool get hasData => data != null;

  /// 成功时执行 [callback]，并返回当前结果以便链式调用。
  Result<T> onSuccess(void Function(T? data) callback) {
    if (isSuccess) {
      callback(data);
    }
    return this;
  }

  /// 空数据状态时执行 [callback]，并返回当前结果。
  Result<T> onEmpty(void Function(T? data) callback) {
    if (isEmpty) {
      callback(data);
    }
    return this;
  }

  /// 失败时执行 [callback]，并返回当前结果。
  Result<T> onFail(void Function(AppException err) callback) {
    final failure = error;
    if (isFailed) {
      callback(failure ?? const AppException(-1, 'Result failed.'));
    }
    return this;
  }

  /// 加载状态时执行 [callback]。
  Result<T> onLoading(void Function() callback) {
    if (isLoading) callback();
    return this;
  }

  /// 成功时转换数据；失败或空数据保留原状态。
  Result<R> map<R>(R? Function(T? data) callback) {
    if (isFailed) {
      return Result.failRaw<R>(
        error ?? const AppException(-1, 'Result failed.'),
      );
    }
    if (isEmpty) return Result.empty<R>(data: callback(data), error: error);
    if (isLoading) return Result.loading<R>();
    return Result.successValue<R>(callback(data));
  }

  /// 按加载、成功、空数据、失败四种状态分派。
  R fold<R>({
    required R Function() onLoading,
    required R Function(T? data) onSuccess,
    required R Function(T? data, AppException? error) onEmpty,
    required R Function(AppException error) onFailure,
  }) {
    if (isLoading) return onLoading();
    if (isEmpty) return onEmpty(data, error);
    if (isFailed) {
      return onFailure(error ?? const AppException(-1, 'Result failed.'));
    }
    return onSuccess(data);
  }

  /// 成功且包含数据时返回数据，否则返回 [fallback]。
  T getOrElse(T fallback) => isSuccess && data is T ? data as T : fallback;

  /// 成功时返回数据；失败时抛出统一异常。
  T getOrThrow() {
    if (isFailed) {
      throw error ?? StateError('Result failed without an AppException.');
    }
    if (isEmpty) throw StateError('Result is empty.');
    if (!hasData) throw StateError('Result succeeded without data.');
    return data as T;
  }

  /// 创建加载中状态的结果。
  static Result<T> loading<T>() => Result<T>._(status: ResultStatus.loading);

  /// 创建空数据状态的结果，可附带数据或异常。
  static Result<T> empty<T>({T? data, AppException? error}) =>
      Result<T>._(data: data, error: error, status: ResultStatus.empty);

  /// 根据成功响应创建结果。
  static Result<T> success<T>(ResultResponse<T> resp) {
    return Result<T>._(data: resp.data, status: ResultStatus.success);
  }

  /// 根据原始数据创建成功结果。
  static Result<T> successValue<T>(T? data) {
    return Result<T>._(data: data, status: ResultStatus.success);
  }

  /// 根据失败响应创建结果。
  static Result<T> fail<T>(ResultResponse<T> resp) {
    return Result<T>._(error: resp.toException(), status: ResultStatus.failure);
  }

  /// 根据统一异常创建失败结果。
  static Result<T> failRaw<T>(AppException e) {
    return Result<T>._(error: e, status: ResultStatus.failure);
  }
}
