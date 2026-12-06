import 'dart:async';
import 'dart:collection';

/// 可由依赖容器自动释放的对象。
abstract interface class Disposable {
  /// 释放此对象持有的资源。
  FutureOr<void> dispose();
}

/// 可由依赖容器自动关闭的对象。
abstract interface class Closeable {
  /// 关闭此对象持有的资源。
  FutureOr<void> close();
}

/// 依赖未注册时抛出的异常。
class DependencyNotFoundException implements Exception {
  /// 创建未注册依赖异常。
  const DependencyNotFoundException(this.type);

  /// 未注册依赖的类型。
  final Type type;

  @override
  String toString() => 'No dependency registered for type $type.';
}

/// 同一依赖类型被重复注册时抛出的异常。
class DuplicateDependencyException implements Exception {
  /// 创建重复注册异常。
  const DuplicateDependencyException(this.type);

  /// 重复注册的类型。
  final Type type;

  @override
  String toString() => 'A dependency is already registered for type $type.';
}

/// 解析过程中检测到循环依赖时抛出的异常。
class CircularDependencyException implements Exception {
  /// 创建循环依赖异常。
  const CircularDependencyException(this.path);

  /// 循环依赖的类型解析路径。
  final List<Type> path;

  @override
  String toString() => 'Circular dependency detected: ${path.join(' -> ')}.';
}

/// 容器关闭时一个或多个依赖释放失败。
class DependencyDisposalException implements Exception {
  /// 创建依赖释放异常。
  const DependencyDisposalException(this.errors);

  /// 释放依赖时产生的异常。
  final List<Object> errors;

  @override
  String toString() =>
      'Failed to dispose ${errors.length} dependency instance(s): '
      '${errors.join('; ')}';
}

typedef _Disposer = FutureOr<void> Function(Object? instance);

class _Registration {
  _Registration({
    required this.singleton,
    required this.create,
    this.dispose,
    this.initialValue,
    this.hasInitialValue = false,
  });

  final bool singleton;
  final Object? Function(DependencyContainer container) create;
  final _Disposer? dispose;
  Object? initialValue;
  bool hasInitialValue;

  Object? resolve(
    Type type,
    DependencyContainer owner,
    DependencyContainer requester,
  ) {
    if (singleton && hasInitialValue) return initialValue;

    final resolutionContainer = singleton ? owner : requester;
    final value = resolutionContainer._resolveWithCycleCheck(type, create);
    if (singleton) {
      initialValue = value;
      hasInitialValue = true;
      owner._track(value, dispose);
    } else {
      requester._track(value, dispose);
    }
    return value;
  }
}

class _OwnedInstance {
  const _OwnedInstance(this.instance, this.dispose);

  final Object? instance;
  final _Disposer? dispose;
}

/// 轻量级依赖注入容器，支持单例、工厂、作用域和资源释放。
///
/// 依赖按类型注册。同一容器中的重复注册默认抛出异常；测试替换依赖时可传入
/// `override: true`。子作用域先解析自身注册，再回退到父容器。
class DependencyContainer {
  /// 创建根容器，或创建一个独立的子作用域。
  ///
  /// 子作用域通常通过父容器的 [createScope] 创建。
  DependencyContainer({DependencyContainer? parent}) : _parent = parent {
    parent?._addChild(this);
  }

  final DependencyContainer? _parent;
  final Map<Type, _Registration> _registrations = {};
  final List<DependencyContainer> _children = [];
  final List<_OwnedInstance> _ownedInstances = [];
  final HashSet<Object> _trackedObjects = HashSet<Object>.identity();
  final List<Type> _resolutionPath = [];
  bool _isClosed = false;
  Future<void>? _closeFuture;

  /// 此容器是否已关闭。
  bool get isClosed => _isClosed;

  /// 在此容器中注册已有单例实例。
  ///
  /// 对象实现 [Disposable] 或 [Closeable] 时会在容器关闭时自动释放。
  /// 也可通过 [dispose] 为其他对象指定释放回调。已有实例默认由容器管理。
  void registerSingleton<T>(
    T instance, {
    FutureOr<void> Function(T instance)? dispose,
    bool override = false,
  }) {
    _ensureOpen();
    _checkRegistration<T>(override);
    final registration = _Registration(
      singleton: true,
      hasInitialValue: true,
      initialValue: instance,
      create: (_) => instance,
      dispose: dispose == null ? null : (value) => dispose(value as T),
    );
    _registrations[T] = registration;
    _track(instance, registration.dispose);
  }

  /// 注册一个单例工厂，在第一次 [get] 时创建并缓存实例。
  void registerLazySingleton<T>(
    T Function(DependencyContainer container) factory, {
    FutureOr<void> Function(T instance)? dispose,
    bool override = false,
  }) {
    _register<T>(
      singleton: true,
      factory: factory,
      dispose: dispose == null ? null : (value) => dispose(value as T),
      override: override,
    );
  }

  /// 注册一个工厂，每次 [get] 都创建新实例。
  ///
  /// 每个返回对象都会由当前解析作用域追踪；若其实现 [Disposable] 或
  /// [Closeable]，会在该作用域关闭时释放。需跨作用域保留的对象应注册为单例。
  void registerFactory<T>(
    T Function(DependencyContainer container) factory, {
    FutureOr<void> Function(T instance)? dispose,
    bool override = false,
  }) {
    _register<T>(
      singleton: false,
      factory: factory,
      dispose: dispose == null ? null : (value) => dispose(value as T),
      override: override,
    );
  }

  /// 获取类型为 [T] 的依赖；子作用域优先使用自身注册，再查找父容器。
  T get<T>() {
    _ensureOpen();
    final (owner, registration) = _findRegistration<T>();
    final value = registration.resolve(T, owner, this);
    if (value is T) return value;
    throw StateError(
      'Registered dependency for $T returned ${value.runtimeType}.',
    );
  }

  /// 在当前容器下创建隔离的子作用域。
  DependencyContainer createScope() {
    _ensureOpen();
    return DependencyContainer(parent: this);
  }

  /// 关闭此容器及其子作用域，并逆序释放容器所拥有的依赖。
  ///
  /// 重复调用会等待同一次关闭操作。关闭失败时仍会尝试释放其余实例，最后以
  /// [DependencyDisposalException] 汇报所有释放异常。
  Future<void> close() => _closeFuture ??= _close();

  Future<void> _close() async {
    if (_isClosed) return;
    _isClosed = true;
    final errors = <Object>[];

    for (final child in _children.reversed.toList()) {
      try {
        await child.close();
      } on DependencyDisposalException catch (error) {
        errors.addAll(error.errors);
      } catch (error) {
        errors.add(error);
      }
    }
    _children.clear();

    for (final owned in _ownedInstances.reversed) {
      try {
        await _dispose(owned);
      } catch (error) {
        errors.add(error);
      }
    }
    _ownedInstances.clear();
    _registrations.clear();
    _parent?._removeChild(this);

    if (errors.isNotEmpty) {
      throw DependencyDisposalException(List.unmodifiable(errors));
    }
  }

  void _register<T>({
    required bool singleton,
    required T Function(DependencyContainer container) factory,
    required _Disposer? dispose,
    required bool override,
  }) {
    _ensureOpen();
    _checkRegistration<T>(override);
    _registrations[T] = _Registration(
      singleton: singleton,
      create: (container) => factory(container),
      dispose: dispose,
    );
  }

  void _checkRegistration<T>(bool override) {
    if (_registrations.containsKey(T) && !override) {
      throw DuplicateDependencyException(T);
    }
  }

  (DependencyContainer, _Registration) _findRegistration<T>() {
    final registration = _registrations[T];
    if (registration != null) return (this, registration);
    final parent = _parent;
    if (parent != null) return parent._findRegistration<T>();
    throw DependencyNotFoundException(T);
  }

  Object? _resolveWithCycleCheck(
    Type type,
    Object? Function(DependencyContainer container) create,
  ) {
    if (_resolutionPath.contains(type)) {
      throw CircularDependencyException([..._resolutionPath, type]);
    }
    _resolutionPath.add(type);
    try {
      return create(this);
    } finally {
      _resolutionPath.removeLast();
    }
  }

  void _track(Object? instance, _Disposer? disposer) {
    if (instance == null || !_trackedObjects.add(instance)) return;
    if (disposer != null || instance is Disposable || instance is Closeable) {
      _ownedInstances.add(_OwnedInstance(instance, disposer));
    }
  }

  Future<void> _dispose(_OwnedInstance owned) async {
    final instance = owned.instance;
    final dispose = owned.dispose;
    if (dispose != null) {
      await dispose(instance);
    } else if (instance is Disposable) {
      await instance.dispose();
    } else if (instance is Closeable) {
      await instance.close();
    }
  }

  void _ensureOpen() {
    if (_isClosed) throw StateError('Dependency container is closed.');
  }

  void _addChild(DependencyContainer child) {
    _ensureOpen();
    _children.add(child);
  }

  void _removeChild(DependencyContainer child) {
    _children.remove(child);
  }
}
