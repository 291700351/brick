/// 存储相关 package 的兼容聚合入口。
///
/// 新项目可按需直接依赖 Repository 契约、加密安全、Hive 或 Drift 子包。
library;

export 'package:brick_repository/brick_repository.dart';
export 'package:brick_storage_drift/brick_storage_drift.dart';
export 'package:brick_storage_hive/brick_storage_hive.dart';
export 'package:brick_storage_security/brick_storage_security.dart';
