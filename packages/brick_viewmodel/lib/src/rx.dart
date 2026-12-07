import 'package:cupertino_ui/cupertino_ui.dart';

import 'rx_tracker.dart';

/// 基于 [ValueNotifier] 的响应式值；在 [Obx] 构建期间读取会自动收集依赖。
class Rx<T> extends ValueNotifier<T> {
  /// 使用初始值创建响应式对象。
  Rx(super.value);

  /// 读取当前值，并在 Obx 构建期间登记本对象为依赖。
  @override
  T get value {
    RxTracker.instance.track(this);
    return super.value;
  }

  /// 更新当前值；新旧值相等时不会通知监听者。
  @override
  set value(T newValue) {
    if (identical(newValue, super.value) || newValue == super.value) {
      return;
    }
    super.value = newValue;
  }

  /// 通知监听者；传入值时同时更新当前值。
  void refresh([T? newValue]) {
    if (newValue != null) {
      super.value = newValue;
    } else {
      // 不修改值，仅主动通知
      notifyListeners();
    }
  }
}

/// 创建指定初始值的 [Rx] 响应式对象。
Rx<T> obs<T>(T value) => Rx<T>(value);

/// 以不可变列表方式维护元素，并在每次修改后通知监听者。
class RxList<T> extends Rx<List<T>> {
  /// 使用 [init] 初始化；未提供时从空列表开始。
  RxList([List<T>? init]) : super(List<T>.unmodifiable(init ?? <T>[]));

  /// 在列表末尾添加元素。
  void add(T item) {
    value = List<T>.unmodifiable([...value, item]);
  }

  /// 在末尾批量追加元素。
  void addAll(Iterable<T> items) {
    final additions = items.toList(growable: false);
    if (additions.isEmpty) return;
    value = List<T>.unmodifiable([...value, ...additions]);
  }

  /// 在指定位置插入元素。
  void insert(int index, T item) {
    if (index < 0 || index > value.length) return;
    final next = List<T>.from(value)..insert(index, item);
    value = List<T>.unmodifiable(next);
  }

  /// 移除满足条件的所有元素。
  void removeWhere(bool Function(T item) test) {
    final next = value.where((item) => !test(item)).toList(growable: false);
    if (next.length == value.length) return;
    value = List<T>.unmodifiable(next);
  }

  /// 移除列表中第一个与 [item] 相等的元素。
  void remove(T item) {
    final next = List<T>.from(value);
    if (!next.remove(item)) return;
    value = List<T>.unmodifiable(next);
  }

  /// 移除指定索引处的元素。
  void removeAt(int index) {
    if (index < 0 || index >= value.length) return;
    final next = List<T>.from(value)..removeAt(index);
    value = List<T>.unmodifiable(next);
  }

  /// 清空列表。
  void clear() {
    if (value.isEmpty) return;
    value = List<T>.unmodifiable(List<T>.empty(growable: true));
  }
}
