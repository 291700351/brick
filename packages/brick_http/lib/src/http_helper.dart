import 'package:dio/dio.dart';

import 'http_builder.dart';

/// 管理默认 Dio 实例，并提供创建独立客户端的便捷方法。
class HttpHelper {
  static Dio? _defaultDio;
  static HttpBuilder? _defaultBuilder;

  /// 使用 [builder] 初始化全局默认 HTTP 客户端，通常在应用启动时调用。
  static void init(HttpBuilder builder) {
    _defaultDio?.close(force: true);
    _defaultBuilder = builder;
    _defaultDio = builder.build();
  }

  /// 当前是否已初始化默认 HTTP 客户端。
  static bool get isInitialized => _defaultDio != null;

  HttpHelper._();

  /// 获取全局默认 Dio 实例。
  ///
  /// 未调用 [init] 时会抛出 [StateError]。
  static Dio get dio {
    if (_defaultDio == null) {
      throw StateError("HttpManager 未初始化，请先调用 HttpManager.init");
    }
    return _defaultDio!;
  }

  /// 获取默认构建器，可复制后修改配置并创建独立 Dio 实例。
  ///
  /// 未调用 [init] 时会抛出 [StateError]。
  static HttpBuilder get defaultBuilder {
    if (_defaultBuilder == null) {
      throw StateError("HttpManager 未初始化，请先调用 HttpManager.init");
    }
    return _defaultBuilder!;
  }

  /// 复制默认配置，应用 [config] 中的局部修改并创建新的 Dio 实例。
  ///
  /// 可用于不同域名或需要独立 HTTP 配置的场景。尚未初始化全局配置时，
  /// 会从默认 [HttpBuilder] 配置开始构建。
  static Dio newDio(void Function(HttpBuilder builder) config) {
    final builder = (_defaultBuilder?.clone() ?? HttpBuilder());
    config(builder);
    return builder.build();
  }

  /// 关闭并清除默认 Dio 和构建器，适用于切换环境等场景。
  static void dispose() {
    if (_defaultDio != null) {
      _defaultDio!.close(force: true);
    }
    _defaultDio = null;
    _defaultBuilder = null;
  }
}
