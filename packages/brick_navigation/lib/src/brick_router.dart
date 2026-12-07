import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 路由定义及其类型安全的导航方法。
abstract class BrickRoute {
  /// 创建路由定义。
  const BrickRoute();

  /// 返回 GoRouter 使用的路由名称。
  String get name;

  /// 转换为 GoRouter 可识别的路由配置。
  RouteBase get routeBase;

  ///shell route
  static BrickShellRoute shell({
    required Widget Function(BuildContext, GoRouterState, Widget) builder,
    String? name,
    List<BrickRoute> routes = const [],
  }) {
    return BrickShellRoute(
      routes: routes.map((route) => route.routeBase).toList(growable: false),
      builder: builder,
    );
  }

  /// 创建不需要路径参数的路由。
  ///
  /// [path] 为路由路径，[builder] 构建目标页面，[name] 可指定路由名称，
  /// [routes] 用于配置子路由。
  static BrickNoArgsRoute noArgs({
    required String path,
    required Widget Function(BuildContext, GoRouterState) builder,
    String? name,
    List<RouteBase> routes = const [],
  }) => BrickNoArgsRoute(
    path: path,
    builder: builder,
    routeName: name,
    routes: routes,
  );

  /// 创建由类型化参数生成路径参数的路由。
  ///
  /// [pathParameters] 将业务参数转换为 GoRouter 的路径参数；其余参数与
  /// [noArgs] 含义相同。
  static BrickTypedRoute<T> withArgs<T>({
    required String path,
    required Map<String, String> Function(T args) pathParameters,
    required Widget Function(BuildContext, GoRouterState) builder,
    String? name,
    List<RouteBase> routes = const [],
  }) => BrickTypedRoute<T>(
    path: path,
    pathParameters: pathParameters,
    builder: builder,
    routeName: name,
    routes: routes,
  );
}

/// Shell Route包装
class BrickShellRoute extends BrickRoute {
  final List<RouteBase> _routes;

  /// 创建目标页面的构建函数。
  final Widget Function(BuildContext, GoRouterState, Widget) builder;

  /// Shell Route包装
  const BrickShellRoute({required this._routes, required this.builder});

  @override
  String get name => "brick_shell";

  @override
  RouteBase get routeBase => ShellRoute(routes: _routes, builder: builder);
}

/// 不需要路径参数的路由定义。
class BrickNoArgsRoute extends BrickRoute {
  /// 路由路径。
  final String path;

  /// 可选的路由名称；未指定时使用 [path]。
  final String? routeName;

  /// 创建目标页面的构建函数。
  final Widget Function(BuildContext, GoRouterState) builder;

  /// 当前路由的子路由。
  final List<RouteBase> routes;

  /// 创建不需要路径参数的路由。
  const BrickNoArgsRoute({
    required this.path,
    required this.builder,
    this.routeName,
    this.routes = const [],
  });

  /// 返回指定名称或路径作为名称的路由标识。
  @override
  String get name => routeName ?? path;

  /// 生成对应的 GoRouter 路由配置。
  @override
  RouteBase get routeBase =>
      GoRoute(path: path, name: name, builder: builder, routes: routes);

  /// 将当前页面栈导航到此路由。
  void go({Map<String, String> queryParameters = const {}, Object? extra}) =>
      BrickRouter._goNamed(
        name,
        queryParameters: queryParameters,
        extra: extra,
      );

  /// 将此路由压入页面栈，并返回页面传回的结果。
  Future<T?> push<T extends Object?>({
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => BrickRouter._pushNamed<T>(
    name,
    queryParameters: queryParameters,
    extra: extra,
  );

  /// 用此路由替换当前页面。
  void replace({
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => BrickRouter._replaceNamed(
    name,
    queryParameters: queryParameters,
    extra: extra,
  );
}

/// 通过业务参数生成路径参数的类型化路由定义。
class BrickTypedRoute<TArgs> extends BrickRoute {
  /// 路由路径。
  final String path;

  /// 可选的路由名称；未指定时使用 [path]。
  final String? routeName;

  /// 将业务参数映射为 GoRouter 路径参数。
  final Map<String, String> Function(TArgs args) pathParameters;

  /// 创建目标页面的构建函数。
  final Widget Function(BuildContext, GoRouterState) builder;

  /// 当前路由的子路由。
  final List<RouteBase> routes;

  /// 创建类型化路由。
  const BrickTypedRoute({
    required this.path,
    required this.pathParameters,
    required this.builder,
    this.routeName,
    this.routes = const [],
  });

  /// 返回指定名称或路径作为名称的路由标识。
  @override
  String get name => routeName ?? path;

  /// 生成对应的 GoRouter 路由配置。
  @override
  RouteBase get routeBase =>
      GoRoute(path: path, name: name, builder: builder, routes: routes);

  /// 将当前页面栈导航到由 [args] 指定的路由。
  void go(
    TArgs args, {
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => BrickRouter._goNamed(
    name,
    pathParameters: pathParameters(args),
    queryParameters: queryParameters,
    extra: extra,
  );

  /// 将由 [args] 指定的路由压入页面栈，并返回页面结果。
  Future<TResult?> push<TResult extends Object?>(
    TArgs args, {
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => BrickRouter._pushNamed<TResult>(
    name,
    pathParameters: pathParameters(args),
    queryParameters: queryParameters,
    extra: extra,
  );

  /// 使用由 [args] 指定的路由替换当前页面。
  void replace(
    TArgs args, {
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => BrickRouter._replaceNamed(
    name,
    pathParameters: pathParameters(args),
    queryParameters: queryParameters,
    extra: extra,
  );
}

/// Brick 应用的全局 GoRouter 实例和导航入口。
class BrickRouter {
  /// 禁止直接创建实例。
  BrickRouter._();

  static GoRouter? _router;

  /// 返回全局路由器；初始化前访问会抛出 [StateError]。
  static GoRouter get router {
    final router = _router;
    if (router == null) {
      throw StateError(
        'BrickRouter is not initialized. Call initialize first.',
      );
    }
    return router;
  }

  /// 初始化全局路由器并注册路由、重定向及观察器。
  ///
  /// 再次调用会先释放先前创建的路由器。
  static void initialize({
    required List<BrickRoute> routes,
    String initialLocation = '/',
    bool debugLogDiagnostics = false,
    List<NavigatorObserver> observers = const [],
    FutureOr<String?> Function(BuildContext, GoRouterState)? redirect,
  }) {
    _router?.dispose();
    _router = GoRouter(
      routes: routes.map((route) => route.routeBase).toList(growable: false),
      initialLocation: initialLocation,
      debugLogDiagnostics: debugLogDiagnostics,
      observers: observers,
      redirect: redirect,
    );
  }

  static void _goNamed(
    String name, {
    Map<String, String> pathParameters = const {},
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => router.goNamed(
    name,
    pathParameters: pathParameters,
    queryParameters: queryParameters,
    extra: extra,
  );

  static Future<T?> _pushNamed<T extends Object?>(
    String name, {
    Map<String, String> pathParameters = const {},
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => router.pushNamed<T>(
    name,
    pathParameters: pathParameters,
    queryParameters: queryParameters,
    extra: extra,
  );

  static void _replaceNamed(
    String name, {
    Map<String, String> pathParameters = const {},
    Map<String, String> queryParameters = const {},
    Object? extra,
  }) => router.replaceNamed(
    name,
    pathParameters: pathParameters,
    queryParameters: queryParameters,
    extra: extra,
  );

  /// 弹出当前页面，并可将 [result] 返回给调用方。
  static void pop<T extends Object?>([T? result]) {
    router.pop<T>(result);
  }

  /// 当前路由栈是否可以弹出页面。
  static bool get canPop => router.canPop();

  /// 释放全局路由器并清除初始化状态。
  static void dispose() {
    _router?.dispose();
    _router = null;
  }
}
