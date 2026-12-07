import 'package:brick_foundation/brick_foundation.dart';

/// 本地存储数据源的公共基类。
///
/// 数据源拥有的资源应在 [close] 中释放。仅借用外部资源的数据源默认不关闭
/// 该资源；其所有者仍需负责释放。
abstract class LocalSource {
  /// 释放此数据源拥有的资源。
  ///
  /// 默认实现不执行操作，适用于不持有需异步关闭资源的数据源。持有文件、
  /// 数据库连接或 box 的实现应覆盖此方法；关闭失败时应抛出异常。
  Future<void> close() async {}
}

/// Repository 使用的统一存储配置。
///
/// 业务仓库只需持有此对象，无需直接引用 Hive、Drift 或具体数据源实现。
class RepositoryStorage {
  /// 创建存储配置，可仅提供 KV、仅提供表或同时提供两者。
  const RepositoryStorage({this.kvSource, this.tableSource});

  /// KV 数据源的异步配置。
  final Future<KVLocalSource?>? kvSource;

  /// 表数据源的异步配置。
  final Future<TableLocalSource<dynamic, dynamic>?>? tableSource;

  /// 是否配置了 KV 数据源。
  bool get hasKVSource => kvSource != null;

  /// 是否配置了表数据源。
  bool get hasTableSource => tableSource != null;
}

/// 键值型本地存储契约，可用于 SharedPreferences、Hive、MMKV 或内存实现。
///
/// 值类型由各读写方法声明，因此同一个数据源可以保存不同类型的值。实现方
/// 应在读取值与请求类型不匹配时返回失败结果。
abstract class KVLocalSource extends LocalSource {
  /// 根据 [key] 读取 [T] 类型数据；键不存在时成功返回空值。
  Future<Result<T?>> get<T>(String key);

  /// 检查 key 是否存在。
  ///
  /// 默认实现以读取值是否为 null 判断；如果存储允许写入 null，具体实现应
  /// 覆盖此方法以检查 key 本身是否存在。
  Future<Result<bool>> containsKey(String key) async {
    try {
      final result = await get<Object?>(key);
      if (!result.isSuccess) return _failureFrom<bool>(result);
      return Result.successValue(result.data != null);
    } catch (error, stackTrace) {
      return _mapFailure<bool>(error, stackTrace);
    }
  }

  /// 将 [T] 类型的 [data] 写入 [key]。
  Future<Result<bool>> save<T>(String key, T data);

  /// 批量读取 [T] 类型的数据。缺失的 key 也会出现在结果中，其值为 null。
  Future<Result<Map<String, T?>>> getAll<T>(Iterable<String> keys) async {
    try {
      final values = <String, T?>{};
      for (final key in keys) {
        final result = await get<T>(key);
        if (!result.isSuccess) return _failureFrom<Map<String, T?>>(result);
        values[key] = result.data;
      }
      return Result.successValue(Map.unmodifiable(values));
    } catch (error, stackTrace) {
      return _mapFailure<Map<String, T?>>(error, stackTrace);
    }
  }

  /// 批量保存 [T] 类型的数据。失败时已完成的前序写入不会自动回滚。
  Future<Result<bool>> saveAll<T>(Map<String, T> values) async {
    try {
      for (final entry in values.entries) {
        final result = await save<T>(entry.key, entry.value);
        if (!result.isSuccess || result.data != true) {
          if (!result.isSuccess) return _failureFrom<bool>(result);
          return Result.successValue(false);
        }
      }
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return _mapFailure<bool>(error, stackTrace);
    }
  }

  /// 删除 [key] 对应的数据。
  Future<Result<bool>> delete(String key);

  /// 获取缓存的绝对过期时间（Unix 毫秒）。成功且值为 null 表示没有过期时间；
  /// 失败表示存储读取错误。
  Future<Result<int?>> getTs(String tsKey);

  /// 设置缓存的绝对过期时间（Unix 毫秒）。
  Future<Result<bool>> setTs(String tsKey, int timestampMs);

  /// 幂等删除缓存过期时间，但保留业务数据。
  Future<Result<bool>> deleteTs(String tsKey);

  /// 删除 key 及配套的时间戳 key。
  ///
  /// 存储可用事务或原子批量操作时应覆盖此方法。
  Future<Result<bool>> deleteWithTs(String key) async {
    try {
      final valueResult = await delete(key);
      if (!valueResult.isSuccess || valueResult.data != true) {
        return valueResult;
      }
      final timestampResult = await deleteTs('$key::ts');
      if (!timestampResult.isSuccess || timestampResult.data != true) {
        return timestampResult;
      }
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return _mapFailure<bool>(error, stackTrace);
    }
  }

  /// 清除此数据源管理的全部数据。
  Future<Result<bool>> clear();
}

/// 表结构型本地存储契约，可用于 SQLite、Isar 等数据库实现。
abstract class TableLocalSource<T, ID> extends LocalSource {
  /// 插入或更新一条实体。
  Future<Result<bool>> insert(T entity);

  /// 根据主键 [id] 删除一条记录。
  Future<Result<bool>> deleteById(ID id);

  /// 更新已有实体。
  Future<Result<bool>> update(T entity);

  /// 根据主键 [id] 查询实体；记录不存在时成功返回空值。
  Future<Result<T?>> findById(ID id);

  /// 查询此数据源中的全部实体。
  Future<Result<List<T>>> findAll();

  /// 批量插入/更新。失败时已完成的前序写入不会自动回滚。
  Future<Result<bool>> insertAll(Iterable<T> entities) async {
    try {
      for (final entity in entities) {
        final result = await insert(entity);
        if (!result.isSuccess || result.data != true) {
          if (!result.isSuccess) return _failureFrom<bool>(result);
          return Result.successValue(false);
        }
      }
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return _mapFailure<bool>(error, stackTrace);
    }
  }

  /// 根据主键批量删除。失败时已完成的前序删除不会自动回滚。
  Future<Result<bool>> deleteAllByIds(Iterable<ID> ids) async {
    try {
      for (final id in ids) {
        final result = await deleteById(id);
        if (!result.isSuccess || result.data != true) {
          if (!result.isSuccess) return _failureFrom<bool>(result);
          return Result.successValue(false);
        }
      }
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return _mapFailure<bool>(error, stackTrace);
    }
  }

  /// 判断主键对应的记录是否存在。
  Future<Result<bool>> existsById(ID id) async {
    try {
      final result = await findById(id);
      if (!result.isSuccess) return _failureFrom<bool>(result);
      return Result.successValue(result.data != null);
    } catch (error, stackTrace) {
      return _mapFailure<bool>(error, stackTrace);
    }
  }

  /// 记录数。存储实现可覆盖此方法以执行高效的 COUNT 查询。
  Future<Result<int>> count() async {
    try {
      final result = await findAll();
      if (!result.isSuccess) return _failureFrom<int>(result);
      return Result.successValue(result.data?.length ?? 0);
    } catch (error, stackTrace) {
      return _mapFailure<int>(error, stackTrace);
    }
  }

  /// 分页查询，页码 [page] 从 1 开始，[pageSize] 必须大于 0。
  Future<Result<List<T>>> findPage({required int page, required int pageSize});

  /// 清除此数据源对应表中的全部记录。
  Future<Result<bool>> clear();
}

Result<T> _failureFrom<T>(Result<Object?> result) => Result.failRaw(
  result.error ??
      AppException.localized(-1, BrickMessage.storageOperationFailed),
);

Result<T> _mapFailure<T>(Object error, StackTrace stackTrace) =>
    Result.failRaw(ExceptionMapper.map(error, stackTrace));
