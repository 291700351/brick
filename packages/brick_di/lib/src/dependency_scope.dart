import 'dart:async';

import 'package:flutter/widgets.dart';

import 'dependency_container.dart';

/// 将依赖容器提供给子树，并可为页面创建独立的子作用域。
///
/// 直接使用 [DependencyScope] 会创建 [parent] 的子作用域，并在 Widget
/// 移除时关闭它。使用 [DependencyScope.value] 只提供已有容器，不负责关闭。
///
/// 此 Widget 不依赖特定路由器。可在任意路由页面的 builder 中使用，让页面
/// 作用域跟随页面 Widget 的插入和移除。
class DependencyScope extends StatefulWidget {
  /// 为页面创建并管理一个新的依赖作用域。
  const DependencyScope({
    required this.parent,
    required this.child,
    this.configure,
    super.key,
  }) : _value = null;

  /// 在子树中提供已有容器，不接管其资源释放。
  const DependencyScope.value({
    required DependencyContainer container,
    required this.child,
    super.key,
  }) : parent = null,
       _value = container,
       configure = null;

  /// 创建页面子作用域时使用的父容器。
  final DependencyContainer? parent;
  final DependencyContainer? _value;

  /// 使用新作用域时，在子树构建前注册页面依赖。
  final void Function(DependencyContainer scope)? configure;

  /// 被此作用域包裹的 Widget。
  final Widget child;

  /// 返回最近的依赖容器；找不到时抛出 [FlutterError]。
  static DependencyContainer of(BuildContext context) {
    final container = maybeOf(context);
    if (container == null) {
      throw FlutterError(
        'DependencyScope.of() called with a context that does not contain '
        'a DependencyScope.',
      );
    }
    return container;
  }

  /// 返回最近的依赖容器；找不到时返回 `null`。
  static DependencyContainer? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_DependencyContainerProvider>()
      ?.container;

  @override
  State<DependencyScope> createState() => _DependencyScopeState();
}

class _DependencyScopeState extends State<DependencyScope> {
  late final DependencyContainer _container;
  late final bool _ownsContainer;

  @override
  void initState() {
    super.initState();
    final value = widget._value;
    if (value != null) {
      _container = value;
      _ownsContainer = false;
      return;
    }

    final parent = widget.parent!;
    _container = parent.createScope();
    _ownsContainer = true;
    try {
      widget.configure?.call(_container);
    } catch (_) {
      _closeContainer();
      rethrow;
    }
  }

  @override
  void dispose() {
    if (_ownsContainer) _closeContainer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _DependencyContainerProvider(container: _container, child: widget.child);

  void _closeContainer() {
    unawaited(
      _container.close().catchError((Object error, StackTrace stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'brick_di',
            context: ErrorDescription(
              'while closing a dependency scope removed from the widget tree',
            ),
          ),
        );
      }),
    );
  }
}

class _DependencyContainerProvider extends InheritedWidget {
  const _DependencyContainerProvider({
    required this.container,
    required super.child,
  });

  final DependencyContainer container;

  @override
  bool updateShouldNotify(_DependencyContainerProvider oldWidget) =>
      container != oldWidget.container;
}
