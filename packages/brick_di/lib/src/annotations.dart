import 'dependency_container.dart';

/// 依赖的创建和共享生命周期。
enum DependencyLifetime {
  /// 在注册容器中共享一个实例。
  singleton,

  /// 每次解析时创建新实例。
  factory,
}

/// 标记可由依赖注入容器提供的类型。
class Injectable {
  /// 创建可注入类型标记。
  ///
  /// [lifetime] 默认为每次解析创建新实例；[as] 可指定注册时使用的抽象类型。
  const Injectable({this.lifetime = DependencyLifetime.factory, this.as});

  /// 此类型的默认生命周期。
  final DependencyLifetime lifetime;

  /// 此类型实现并希望注册的抽象类型。
  final Type? as;
}

/// 标记应由依赖注入容器解析的构造函数或成员。
///
/// 代码生成器支持标记构造函数、可写实例字段或实例方法。
class Inject {
  /// 创建注入标记。
  const Inject();
}

/// 标记应用依赖注册代码的唯一生成入口。
///
/// 生成器会扫描应用 package 的 `lib/` 目录，集中处理其中标注的
/// [Injectable] 类型，并仅为此模块生成一份注册代码。
class AppModule {
  /// 创建应用容器模块标记。
  const AppModule();
}

/// 标记应按当前注册容器的作用域共享的依赖。
///
/// 生成器会将此类型放入 `register...Scope()` 方法，并以延迟单例方式注册。
/// 在 [DependencyContainer] 子作用域调用该方法即可让实例随作用域释放。
class Scoped {
  /// 创建作用域依赖标记。
  const Scoped();
}
