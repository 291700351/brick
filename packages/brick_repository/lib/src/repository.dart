import 'package:brick_foundation/brick_foundation.dart';

import 'cache_policy.dart';
import 'data_strategy.dart';
import 'fetch_strategy.dart';
import 'local_source.dart';

/// 仓库关闭时资源释放失败的统一异常。
class RepositoryDisposalException implements Exception {
  /// 创建资源释放异常。
  const RepositoryDisposalException(this.errors);

  /// 本次关闭过程中收集到的异常。
  final List<Object> errors;

  @override
  String toString() =>
      'Failed to close repository resources: ${errors.join('; ')}';
}

/// 提供统一的数据获取策略及 KV、表存储操作。
///
/// 应用可继承此类创建业务仓库，并在构造时注入存储契约。业务仓库调用
/// [kvSave]、[kvGet]、[tableInsert] 等方法时，无需关心具体存储引擎。
class Repository {
  /// 创建仓库并可选注入 KV 和表数据源。
  ///
  /// [kvSource] 与 [tableSource] 是适配器实现的抽象契约，不应在业务操作中重复传递。
  Repository({
    RepositoryStorage? storage,
    Future<KVLocalSource?>? kvSource,
    Future<TableLocalSource<dynamic, dynamic>?>? tableSource,
  }) {
    if (storage != null && (kvSource != null || tableSource != null)) {
      throw ArgumentError(
        'Use Repository(storage: ...) or the legacy source parameters, '
        'not both.',
      );
    }
    _storage =
        storage ??
        RepositoryStorage(kvSource: kvSource, tableSource: tableSource);
  }

  /// 可选的统一存储配置。
  ///
  /// 业务仓库应优先通过此对象接收存储依赖，避免直接耦合 KV/Table 实现。
  late final RepositoryStorage _storage;
  bool _isClosed = false;
  Future<void>? _closeFuture;

  /// 此仓库是否已关闭。
  bool get isClosed => _isClosed;

  ///释放资源
  Future<void> close() => _closeFuture ??= _close();

  Future<void> _close() async {
    if (_isClosed) return;
    _isClosed = true;
    final errors = <Object>[];

    for (final future in [_storage.kvSource, _storage.tableSource]) {
      if (future == null) continue;
      try {
        final source = await future;
        if (source != null) await source.close();
      } catch (error) {
        errors.add(error);
      }
    }

    if (errors.isNotEmpty) {
      throw RepositoryDisposalException(List<Object>.unmodifiable(errors));
    }
  }

  void _ensureOpen() {
    if (_isClosed) throw StateError('Repository is closed.');
  }

  String _timestampKey(String key) => '$key::ts';

  /// 按指定策略组合远端、本地和缓存操作。
  ///
  /// [cacheKey] 用于 `localFirst` 策略合并相同类型、相同键的并发远端请求。
  Future<Result<R>> fetch<R>({
    Future<Result<R>> Function()? remote,
    Future<Result<R>> Function()? local,
    Future<bool> Function(R?)? localSaver,
    Future<Result<R>> Function()? localProvider,
    DataStrategy strategy = DataStrategy.remoteOnly,
    FetchStrategy<R>? fetchStrategy,
    String? cacheKey,
  }) async {
    _ensureOpen();
    final effectiveStrategy =
        fetchStrategy ?? FetchStrategy.fromDataStrategy(strategy);
    return effectiveStrategy.execute(
      remote: remote,
      local: local ?? localProvider,
      localSaver: localSaver,
      localProvider: localProvider,
      cacheKey: cacheKey,
    );
  }

  /// 仅访问远端数据源。
  Future<Result<R>> remoteOnly<R>(Future<Result<R>> Function() remote) async {
    _ensureOpen();
    try {
      return await remote();
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 仅访问本地数据源。
  Future<Result<R>> localOnly<R>(Future<Result<R>> Function() local) async {
    _ensureOpen();
    try {
      return await local();
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 优先访问远端源，失败时尝试从本地提供器读取。
  Future<Result<R>> remoteFirst<R>(
    Future<Result<R>> Function()? remote,
    Future<bool> Function(R?)? localSaver,
    Future<Result<R>> Function()? localProvider,
  ) {
    _ensureOpen();
    return RemoteFirstFetchStrategy<R>().execute(
      remote: remote,
      localSaver: localSaver,
      localProvider: localProvider,
    );
  }

  /// 优先返回本地缓存，并在后台刷新远端数据。
  ///
  /// 本地没有可用数据时等待远端结果。可通过 [cacheKey] 合并同一缓存键的并发请求。
  Future<Result<R>> localFirst<R>(
    Future<Result<R>> Function()? remote,
    Future<bool> Function(R?)? localSaver,
    Future<Result<R>> Function()? localProvider, {
    String? cacheKey,
  }) {
    _ensureOpen();
    return LocalFirstFetchStrategy<R>().execute(
      remote: remote,
      localSaver: localSaver,
      localProvider: localProvider,
      cacheKey: cacheKey,
    );
  }

  /// 将异步 API 响应转换为统一结果，并映射请求期间抛出的异常。
  Future<Result<R>> wrapResponse<R>(Future<ApiResponse<R>> future) async {
    _ensureOpen();
    try {
      final response = await future;
      return response.isSuccess
          ? Result.success(response)
          : Result.fail(response);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 将普通异步值转换为统一成功结果，并映射任务异常。
  Future<Result<R>> wrapValue<R>(Future<R> future) async {
    _ensureOpen();
    try {
      return Result.successValue(await future);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 保存 KV 数据，并按需写入绝对过期时间。
  Future<Result<bool>> kvSave<V>(
    String key,
    V value, {
    CachePolicy policy = const CachePolicy(),
  }) async {
    _ensureOpen();
    final source = await _storage.kvSource;
    if (source == null) return _missingSource<bool>('KV');
    if (!policy.enabled) return Result.successValue(false);

    final result = await source.save<V>(key, value);
    if (!result.isSuccess || result.data != true) return result;

    if (policy.maxAge == null) {
      final timestampResult = await source.deleteTs(_timestampKey(key));
      if (!timestampResult.isSuccess || timestampResult.data != true) {
        await source.deleteWithTs(key);
        return timestampResult;
      }
      return result;
    }

    final expiresAt = policy.expirationFrom(DateTime.now());
    if (expiresAt != null) {
      final timestampResult = await source.setTs(
        _timestampKey(key),
        expiresAt.millisecondsSinceEpoch,
      );
      if (!timestampResult.isSuccess || timestampResult.data != true) {
        await source.deleteWithTs(key);
        return timestampResult;
      }
    }
    return result;
  }

  /// 读取 KV 数据，并校验已保存的缓存过期时间。
  Future<Result<V?>> kvGet<V>(
    String key, {
    CachePolicy policy = const CachePolicy(),
  }) async {
    _ensureOpen();
    final source = await _storage.kvSource;
    if (source == null) return _missingSource<V?>('KV');
    if (!policy.enabled) {
      return Result.failRaw(
        AppException.localized(-201, BrickMessage.cacheDisabled),
      );
    }

    final localResult = await source.get<V>(key);
    if (!localResult.isSuccess) return _copyFailure<V?>(localResult);
    final value = localResult.data;

    final timestampResult = await source.getTs(_timestampKey(key));
    if (!timestampResult.isSuccess) {
      return Result.failRaw(
        timestampResult.error ??
            AppException.localized(-202, BrickMessage.cacheTimestampReadFailed),
      );
    }
    if (timestampResult.data == null && policy.maxAge != null) {
      await source.deleteWithTs(key);
      return Result.failRaw(
        AppException.localized(-200, BrickMessage.cacheTimestampMissing),
      );
    }
    if (timestampResult.data != null) {
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(
        timestampResult.data!,
      );
      if (!policy.isValidUntil(expiresAt)) {
        await source.deleteWithTs(key);
        return Result.failRaw(
          AppException.localized(-200, BrickMessage.cacheExpired),
        );
      }
    }
    return Result.successValue(value);
  }

  /// 检查 KV 键是否存在。
  Future<Result<bool>> kvContains(String key) async {
    _ensureOpen();
    final source = await _storage.kvSource;
    return source == null
        ? Future.value(_missingSource<bool>('KV'))
        : source.containsKey(key);
  }

  /// 批量读取 KV 数据。
  Future<Result<Map<String, V?>>> kvGetAll<V>(Iterable<String> keys) async {
    _ensureOpen();
    final source = await _storage.kvSource;
    if (source == null) return _missingSource<Map<String, V?>>('KV');
    final result = await source.getAll<V>(keys);
    if (!result.isSuccess) return _copyFailure<Map<String, V?>>(result);
    final data = result.data;
    if (data == null) {
      return _copyFailure<Map<String, V?>>(
        Result.failRaw(
          AppException.localized(-205, BrickMessage.storageOperationFailed),
        ),
      );
    }
    return Result.successValue(Map.unmodifiable(data));
  }

  /// 批量保存 KV 数据，不设置 TTL。
  Future<Result<bool>> kvSaveAll<V>(Map<String, V> values) async {
    _ensureOpen();
    final source = await _storage.kvSource;
    return source == null
        ? Future.value(_missingSource<bool>('KV'))
        : source.saveAll<V>(values);
  }

  /// 删除 KV 数据及其缓存过期元数据。
  Future<Result<bool>> kvDelete(String key) async {
    _ensureOpen();
    final source = await _storage.kvSource;
    return source == null
        ? Future.value(_missingSource<bool>('KV'))
        : source.deleteWithTs(key);
  }

  /// 删除多个 KV 键及其配套过期元数据。
  Future<Result<bool>> kvDeleteAll(Iterable<String> keys) async {
    _ensureOpen();
    final source = await _storage.kvSource;
    if (source == null) return _missingSource<bool>('KV');

    for (final key in keys) {
      final result = await source.deleteWithTs(key);
      if (!result.isSuccess) return _copyFailure<bool>(result);
      if (result.data != true) return Result.successValue(false);
    }
    return Result.successValue(true);
  }

  /// 清除此 KV 数据源的全部数据。
  Future<Result<bool>> kvClear() async {
    _ensureOpen();
    final source = await _storage.kvSource;
    return source == null
        ? Future.value(_missingSource<bool>('KV'))
        : source.clear();
  }

  /// 插入或更新单条表实体。
  Future<Result<bool>> tableInsert<E>(E entity) async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<bool>('Table'))
        : source.insert(entity);
  }

  /// 插入或更新表实体的语义化别名。
  Future<Result<bool>> tableUpsert<E>(E entity) => tableInsert<E>(entity);

  /// 批量插入或更新表实体。
  Future<Result<bool>> tableInsertAll<E>(Iterable<E> entities) async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<bool>('Table'))
        : source.insertAll(entities);
  }

  /// 根据主键删除表记录。
  Future<Result<bool>> tableDeleteById<Key>(Key id) async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<bool>('Table'))
        : source.deleteById(id);
  }

  /// 更新已有表实体。
  Future<Result<bool>> tableUpdate<E>(E entity) async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<bool>('Table'))
        : source.update(entity);
  }

  /// 根据主键查询表记录。
  Future<Result<E?>> tableFindById<E, Key>(Key id) async {
    _ensureOpen();
    final source = await _storage.tableSource;
    if (source == null) return _missingSource<E?>('Table');
    final result = await source.findById(id);
    if (!result.isSuccess) return _copyFailure<E?>(result);
    final entity = result.data;
    if (entity != null && entity is! E) {
      return _typeMismatch<E?>('Table', entity);
    }
    return Result.successValue(entity as E?);
  }

  /// 判断主键对应的表记录是否存在。
  Future<Result<bool>> tableExistsById<Key>(Key id) async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<bool>('Table'))
        : source.existsById(id);
  }

  /// 查询全部表记录。
  Future<Result<List<E>>> tableFindAll<E>() async {
    _ensureOpen();
    final source = await _storage.tableSource;
    if (source == null) return _missingSource<List<E>>('Table');
    final result = await source.findAll();
    if (!result.isSuccess) return _copyFailure<List<E>>(result);
    final data = result.data;
    if (data == null) {
      return Result.failRaw(
        AppException.localized(-205, BrickMessage.storageOperationFailed),
      );
    }
    final entities = <E>[];
    for (final entity in data) {
      if (entity is! E) return _typeMismatch<List<E>>('Table', entity);
      entities.add(entity);
    }
    return Result.successValue(List.unmodifiable(entities));
  }

  /// 按页查询表记录，页码从 1 开始。
  Future<Result<List<E>>> tableFindPage<E>({
    required int page,
    required int pageSize,
  }) async {
    _ensureOpen();
    if (page < 1 || pageSize < 1) {
      return Result.failRaw(
        AppException.localized(-2003, BrickMessage.invalidPage),
      );
    }
    final source = await _storage.tableSource;
    if (source == null) return _missingSource<List<E>>('Table');
    final result = await source.findPage(page: page, pageSize: pageSize);
    if (!result.isSuccess) return _copyFailure<List<E>>(result);
    final data = result.data;
    if (data == null) {
      return Result.failRaw(
        AppException.localized(-205, BrickMessage.storageOperationFailed),
      );
    }
    final entities = <E>[];
    for (final entity in data) {
      if (entity is! E) return _typeMismatch<List<E>>('Table', entity);
      entities.add(entity);
    }
    return Result.successValue(List.unmodifiable(entities));
  }

  /// 根据多个主键批量删除表记录。
  Future<Result<bool>> tableDeleteAllByIds<Key>(Iterable<Key> ids) async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<bool>('Table'))
        : source.deleteAllByIds(ids);
  }

  /// 查询表记录总数。
  Future<Result<int>> tableCount() async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<int>('Table'))
        : source.count();
  }

  /// 清除此表数据源中的全部记录。
  Future<Result<bool>> tableClear() async {
    _ensureOpen();
    final source = await _storage.tableSource;
    return source == null
        ? Future.value(_missingSource<bool>('Table'))
        : source.clear();
  }

  Result<R> _missingSource<R>(String sourceName) => Result.failRaw(
    AppException.localized(
      -203,
      BrickMessage.sourceNotConfigured,
      argument: sourceName,
    ),
  );

  Result<R> _typeMismatch<R>(String sourceName, Object value) => Result.failRaw(
    AppException(
      -204,
      BrickLocalizations.forLocale(null).text(
        BrickMessage.sourceTypeMismatch,
        argument: sourceName,
        argument2: value.runtimeType,
      ),
      localizationKey: BrickMessage.sourceTypeMismatch,
      messageArgument: sourceName,
      messageArgument2: value.runtimeType,
    ),
  );

  Result<R> _copyFailure<R>(Result<dynamic> result) => Result.failRaw(
    result.error ??
        AppException.localized(-1, BrickMessage.storageOperationFailed),
  );
}
