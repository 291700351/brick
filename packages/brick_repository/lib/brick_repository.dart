/// 提供 KV/Table 本地存储契约、缓存策略和通用 Repository 操作。
///
/// 可单独依赖此 package 为其他存储引擎实现适配器。
library;

export 'src/cache_policy.dart';
export 'src/data_strategy.dart';
export 'src/fetch_strategy.dart';
export 'src/local_source.dart';
export 'src/repository.dart';

export 'package:brick_foundation/brick_foundation.dart'
    show AppException, Result;
