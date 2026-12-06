import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hive_flutter/hive_flutter.dart';

/// 负责跨平台初始化 Hive。
///
/// Android、iOS 和桌面平台会将 box 保存在应用文档目录；Web 平台不需要手动
/// 初始化，Hive 会使用浏览器存储。
class BrickHive {
  BrickHive._();

  /// 初始化 Hive，必须在打开 box 或加密 box 前调用。
  ///
  /// [subDir] 指定应用文档目录下的子目录；[path] 可指定原生平台的完整目录。
  /// 两者不能同时传入。Web 平台忽略目录参数并使用浏览器存储。
  static Future<void> initialize({String? subDir, String? path}) async {
    if (subDir != null && path != null) {
      throw ArgumentError('subDir 和 path 不能同时指定。');
    }

    if (path != null && !kIsWeb) {
      Hive.init(path);
      return;
    }

    await Hive.initFlutter(subDir);
  }

  /// 关闭 Hive 管理的所有已打开 box。
  ///
  /// 通常应优先关闭数据源自己拥有的 box。仅在应用存储作用域结束、
  /// 测试清理或确实需要全局关闭 Hive 时调用。此操作会影响所有使用中的 box。
  static Future<void> close() => Hive.close();
}
