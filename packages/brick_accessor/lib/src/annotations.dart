
/// 标记类，自动生成顶层访问器（函数 / getter）
///
/// 示例：
/// ```dart
/// // 默认构造，生成 loginVm(String name, {required int id})
/// @Accessor()
/// class LoginVM {
///   LoginVM(String name, {required int id});
/// }
///
/// // 指定命名构造 fromArgs
/// @Accessor(constructor: "fromArgs")
/// class LoginVM {
///   LoginVM.fromArgs(String name);
/// }
///
/// // 单例缓存，无参推荐开启
/// @Accessor(singleton: true)
/// class UserRepo {}
/// ```
class Accessor {
  const Accessor({
    this.constructor,
    this.singleton = false,
  });

  /// 指定命名构造函数，不传则使用默认无名称构造
  final String? constructor;

  /// 是否单例：开启后内部静态缓存实例
  final bool singleton;
}

/// 访问器入口标记，一个项目只允许存在一个
///
/// 作为代码生成的入口锚点，生成的所有顶层访问器都聚合在该次扫描产物中
class AccessorRoot {
  ///
  const AccessorRoot();
}