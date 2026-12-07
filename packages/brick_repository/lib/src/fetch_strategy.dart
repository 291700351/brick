import 'dart:async';

import 'package:brick_foundation/brick_foundation.dart';

import 'data_strategy.dart';

final Map<String, Future<Result<dynamic>>> _inFlightRequests = {};

/// 可组合的数据获取策略接口。
///
/// 通过将远端、本地和回退逻辑抽象为对象，便于扩展自定义读取模式。
abstract class FetchStrategy<T> {
  /// 创建数据获取策略。
  const FetchStrategy();

  /// 按策略读取数据，并可选地将结果写入本地缓存。
  ///
  /// [remote] 提供远端结果，[local] 和 [localProvider] 提供本地结果，
  /// [localSaver] 写入缓存；[cacheKey] 可用于合并相同键的并发请求。
  Future<Result<T>> execute({
    Future<Result<T>> Function()? remote,
    Future<Result<T>> Function()? local,
    Future<bool> Function(T?)? localSaver,
    Future<Result<T>> Function()? localProvider,
    String? cacheKey,
  });

  /// 将枚举策略转换为对应的内置策略对象。
  static FetchStrategy<T> fromDataStrategy<T>(DataStrategy strategy) {
    switch (strategy) {
      case DataStrategy.remoteOnly:
        return RemoteOnlyFetchStrategy<T>();
      case DataStrategy.localOnly:
        return LocalOnlyFetchStrategy<T>();
      case DataStrategy.localFirst:
        return LocalFirstFetchStrategy<T>();
      case DataStrategy.remoteFirst:
        return RemoteFirstFetchStrategy<T>();
    }
  }
}

/// 仅执行远端请求的数据策略。
class RemoteOnlyFetchStrategy<T> extends FetchStrategy<T> {
  /// 创建远端优先策略。
  const RemoteOnlyFetchStrategy();

  /// 执行远端请求；未提供远端函数时返回失败结果。
  @override
  Future<Result<T>> execute({
    Future<Result<T>> Function()? remote,
    Future<Result<T>> Function()? local,
    Future<bool> Function(T?)? localSaver,
    Future<Result<T>> Function()? localProvider,
    String? cacheKey,
  }) async {
    if (remote == null) {
      return Result.failRaw(
        AppException.localized(-100, BrickMessage.missingRemote),
      );
    }
    return _callRemote(remote);
  }
}

/// 仅执行本地读取的数据策略。
class LocalOnlyFetchStrategy<T> extends FetchStrategy<T> {
  /// 创建本地读取策略。
  const LocalOnlyFetchStrategy();

  /// 执行本地读取；未提供本地函数时返回失败结果。
  @override
  Future<Result<T>> execute({
    Future<Result<T>> Function()? remote,
    Future<Result<T>> Function()? local,
    Future<bool> Function(T?)? localSaver,
    Future<Result<T>> Function()? localProvider,
    String? cacheKey,
  }) async {
    final localSource = local ?? localProvider;
    if (localSource == null) {
      return Result.failRaw(
        AppException.localized(-101, BrickMessage.missingLocal),
      );
    }
    return _callLocal(localSource);
  }
}

/// 优先读取本地缓存，并在后台刷新远端数据的策略。
class LocalFirstFetchStrategy<T> extends FetchStrategy<T> {
  /// 创建本地优先策略。
  const LocalFirstFetchStrategy();

  /// 优先返回本地结果；本地未命中时等待远端结果。
  ///
  /// 缓存命中后远端刷新在后台运行。提供 [cacheKey] 时，相同类型和键的并发
  /// 远端请求会合并。
  @override
  Future<Result<T>> execute({
    Future<Result<T>> Function()? remote,
    Future<Result<T>> Function()? local,
    Future<bool> Function(T?)? localSaver,
    Future<Result<T>> Function()? localProvider,
    String? cacheKey,
  }) async {
    final localSource = local ?? localProvider;
    Result<T>? localRes;
    if (localSource != null) {
      localRes = await _callLocal(localSource);
    }

    if (localRes != null && (localRes.isSuccess || localRes.isEmpty)) {
      if (remote != null) {
        unawaited(_runRemote(remote, localSaver, cacheKey));
      }
      return localRes;
    }

    if (remote != null) {
      return _runRemote(remote, localSaver, cacheKey);
    }

    if (localRes != null) {
      return localRes;
    }

    return Result.failRaw(
      AppException.localized(-103, BrickMessage.localCacheUnavailable),
    );
  }
}

Future<Result<T>> _runRemote<T>(
  Future<Result<T>> Function() remote,
  Future<bool> Function(T?)? localSaver,
  String? cacheKey,
) async {
  if (cacheKey == null || cacheKey.isEmpty) {
    return _callRemoteAndSave(remote, localSaver);
  }

  final requestKey = '${T.toString()}::$cacheKey';
  final existing = _inFlightRequests[requestKey];
  if (existing != null) {
    final result = await existing;
    if (result is Result<T>) return result;
    return Result.failRaw(
      AppException.localized(-1, BrickMessage.operationFailed),
    );
  }

  final request = _callRemoteAndSave(remote, localSaver);
  final sharedRequest = request.then<Result<dynamic>>((result) => result);
  _inFlightRequests[requestKey] = sharedRequest;
  try {
    return await request;
  } finally {
    if (identical(_inFlightRequests[requestKey], sharedRequest)) {
      _inFlightRequests.remove(requestKey);
    }
  }
}

Future<Result<T>> _callRemoteAndSave<T>(
  Future<Result<T>> Function() remote,
  Future<bool> Function(T?)? localSaver,
) async {
  final remoteResult = await _callRemote(remote);
  if (remoteResult.isSuccess) {
    try {
      await localSaver?.call(remoteResult.data);
    } catch (_) {
      // A cache write failure must not replace the successful remote result.
    }
  }
  return remoteResult;
}

Future<Result<T>> _callRemote<T>(Future<Result<T>> Function() remote) async {
  try {
    return await remote();
  } catch (error, stackTrace) {
    return Result.failRaw(ExceptionMapper.map(error, stackTrace));
  }
}

Future<Result<T>> _callLocal<T>(Future<Result<T>> Function() local) async {
  try {
    return await local();
  } catch (error, stackTrace) {
    return Result.failRaw(ExceptionMapper.map(error, stackTrace));
  }
}

/// 先读取远端，失败后回退到本地的策略。
class RemoteFirstFetchStrategy<T> extends FetchStrategy<T> {
  /// 创建远端优先并回退本地的策略。
  const RemoteFirstFetchStrategy();

  /// 远端成功时返回远端结果并尝试更新缓存；失败时尝试返回本地结果。
  @override
  Future<Result<T>> execute({
    Future<Result<T>> Function()? remote,
    Future<Result<T>> Function()? local,
    Future<bool> Function(T?)? localSaver,
    Future<Result<T>> Function()? localProvider,
    String? cacheKey,
  }) async {
    final remoteRes = remote == null
        ? null
        : await _callRemoteAndSave(remote, localSaver);
    if (remoteRes != null && remoteRes.isSuccess) {
      return remoteRes;
    }

    final localSource = local ?? localProvider;
    final localRes = localSource == null ? null : await _callLocal(localSource);
    if (localRes != null && localRes.isSuccess) {
      return localRes;
    }

    if (remoteRes != null) {
      return remoteRes;
    }

    if (localRes != null) {
      return localRes;
    }

    return Result.failRaw(
      AppException.localized(-104, BrickMessage.missingRemoteAndLocal),
    );
  }
}
