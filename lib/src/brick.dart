import 'dart:async';

import 'package:brick_http/brick_http.dart';
import 'package:brick_navigation/brick_navigation.dart';
import 'package:brick_ui/brick_ui.dart';
import 'package:flutter/widgets.dart';

/// Brick 应用级初始化入口。
///
/// 初始化全局 HTTP 客户端和默认状态组件，并可选配置全局路由。
class Brick {
  /// 禁止直接创建实例。
  Brick._();

  /// 初始化 Brick 的 HTTP、状态 UI 和可选路由。
  ///
  /// 未提供状态构建器时使用内置默认实现；提供 [routes] 时同时初始化全局路由。
  /// HTTP 配置为必填项。
  static void initialize({
    required HttpBuilder httpBuilder,
    BrickLoadingBuilder? loadingBuilder,
    BrickExceptionBuilder? emptyBuilder,
    BrickExceptionBuilder? errorBuilder,
    List<BrickRoute>? routes,
    String initialLocation = '/',
    bool debugLogRouteDiagnostics = false,
    List<NavigatorObserver> routeObservers = const [],
    FutureOr<String?> Function(BuildContext, GoRouterState)? redirect,
  }) {
    HttpHelper.init(httpBuilder);
    DefaultStateWidgets.configure(
      loadingBuilder: loadingBuilder,
      emptyBuilder: emptyBuilder,
      errorBuilder: errorBuilder,
    );
    if (routes != null) {
      BrickRouter.initialize(
        routes: routes,
        initialLocation: initialLocation,
        debugLogDiagnostics: debugLogRouteDiagnostics,
        observers: routeObservers,
        redirect: redirect,
      );
    }
  }
}
