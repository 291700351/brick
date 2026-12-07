import 'package:brick_foundation/brick_foundation.dart';
import 'package:brick_repository/brick_repository.dart';

import 'package:drift/drift.dart' as drift;

/// 基于 Drift 的 [TableLocalSource] 实现。
///
/// 使用 [toRow] 和 [fromRow] 在业务模型与生成的 Drift 行之间转换。通过
/// [whereId] 提供主键条件。分页从第 1 页开始；建议提供 [orderBy] 以保证结果稳定。
class DriftTableLocalSource<T, ID, Table extends drift.Table, Row>
    extends TableLocalSource<T, ID> {
  /// 执行查询和事务的 Drift 数据库。
  final drift.GeneratedDatabase database;

  /// 此数据源操作的 Drift 表。
  final drift.TableInfo<Table, Row> table;

  /// 将业务实体转换为 Drift 可写入对象。
  final drift.Insertable<Row> Function(T entity) toRow;

  /// 将 Drift 查询行转换为业务实体。
  final T Function(Row row) fromRow;

  /// 为给定主键生成查询表达式。
  final drift.Expression<bool> Function(Table table, ID id) whereId;

  /// 可选的排序规则；设置后可保证查询及分页顺序稳定。
  final List<drift.OrderClauseGenerator<Table>> Function(Table table)? orderBy;

  /// 使用数据库、表及模型转换和主键表达式创建 Drift 数据源。
  DriftTableLocalSource({
    required this.database,
    required this.table,
    required this.toRow,
    required this.fromRow,
    required this.whereId,
    this.orderBy,
  });

  drift.SimpleSelectStatement<Table, Row> _select() {
    final query = database.select(table);
    final order = orderBy?.call(table.asDslTable);
    if (order != null && order.isNotEmpty) query.orderBy(order);
    return query;
  }

  /// 插入或按冲突策略更新单条实体。
  @override
  Future<Result<bool>> insert(T entity) async {
    try {
      await table.insertOnConflictUpdate(toRow(entity));
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 在事务中批量插入或更新实体。
  @override
  Future<Result<bool>> insertAll(Iterable<T> entities) async {
    try {
      final rows = entities.map(toRow).toList(growable: false);
      if (rows.isEmpty) return Result.successValue(true);
      await database.transaction(() async {
        for (final row in rows) {
          await table.insertOnConflictUpdate(row);
        }
      });
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 在事务中批量删除指定主键。
  @override
  Future<Result<bool>> deleteAllByIds(Iterable<ID> ids) async {
    try {
      final idList = ids.toList(growable: false);
      if (idList.isEmpty) return Result.successValue(true);
      await database.transaction(() async {
        for (final id in idList) {
          await table.deleteWhere((row) => whereId(row, id));
        }
      });
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 根据主键删除记录；返回是否删除了记录。
  @override
  Future<Result<bool>> deleteById(ID id) async {
    try {
      final deleted = await table.deleteWhere((row) => whereId(row, id));
      return Result.successValue(deleted > 0);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 替换更新实体；返回数据库报告的更新结果。
  @override
  Future<Result<bool>> update(T entity) async {
    try {
      final updated = await database.update(table).replace(toRow(entity));
      return Result.successValue(updated);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 根据主键查询实体；未找到时返回成功的空值。
  @override
  Future<Result<T?>> findById(ID id) async {
    try {
      final rows = await (database.select(
        table,
      )..where((row) => whereId(row, id))).get();
      return Result.successValue(rows.isEmpty ? null : fromRow(rows.first));
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 查询全部实体，并应用可选排序。
  @override
  Future<Result<List<T>>> findAll() async {
    try {
      final rows = await _select().get();
      return Result.successValue(List.unmodifiable(rows.map(fromRow)));
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 按页码和每页条数查询实体。
  ///
  /// 页码从 1 开始；参数无效或数据库操作失败时返回失败结果。
  @override
  Future<Result<List<T>>> findPage({
    required int page,
    required int pageSize,
  }) async {
    if (page < 1 || pageSize < 1) {
      return Result.failRaw(
        AppException.localized(-2003, BrickMessage.invalidPage),
      );
    }
    try {
      final rows =
          await (_select()..limit(pageSize, offset: (page - 1) * pageSize))
              .get();
      return Result.successValue(List.unmodifiable(rows.map(fromRow)));
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 查询当前表的记录总数。
  @override
  Future<Result<int>> count() async {
    try {
      return Result.successValue(await table.count().getSingle());
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  /// 删除此数据源对应表中的所有记录。
  @override
  Future<Result<bool>> clear() async {
    try {
      await table.deleteAll();
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }
}
