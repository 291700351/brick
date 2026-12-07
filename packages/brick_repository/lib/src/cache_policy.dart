const _unset = Object();

/// 统一描述缓存是否启用以及缓存有效期的策略。
///
/// 通过显式声明缓存是否启用以及缓存 TTL，避免把 `Duration` 散落在业务代码中。
class CachePolicy {
  /// 创建缓存策略。
  ///
  /// [enabled] 控制是否使用缓存；[maxAge] 为缓存有效时长，未设置时不限制时长。
  const CachePolicy({this.enabled = true, this.maxAge});

  /// 是否启用缓存读写。禁用时 Repository 不会返回或保存缓存。
  final bool enabled;

  /// 缓存有效期。为 `null` 表示永不过期。
  final Duration? maxAge;

  /// 是否设置了缓存有效时长。
  bool get hasMaxAge => maxAge != null;

  /// 根据缓存创建时间 [cachedAt] 计算绝对过期时间。
  ///
  /// KV 存储应保存此过期时间，而不是缓存创建时间。策略关闭或未设置有效时长时
  /// 返回 `null`。
  DateTime? expirationFrom(DateTime cachedAt) {
    if (!enabled || maxAge == null) return null;
    return cachedAt.add(maxAge!);
  }

  /// 检查保存的绝对过期时间是否仍有效。
  ///
  /// 启用有效时长时，缺失过期时间视为无效，因为无法判断缓存年龄。
  bool isValidUntil(DateTime? expiresAt) {
    if (!enabled) return false;
    if (expiresAt == null) return maxAge == null;
    return DateTime.now().isBefore(expiresAt);
  }

  /// 返回应用可选覆盖项后的新策略。
  CachePolicy copyWith({bool? enabled, Object? maxAge = _unset}) {
    return CachePolicy(
      enabled: enabled ?? this.enabled,
      maxAge: identical(maxAge, _unset) ? this.maxAge : maxAge as Duration?,
    );
  }

  /// 根据缓存创建时间判断是否可以使用缓存。
  bool shouldUseCache(DateTime? cachedAt) {
    if (!enabled) return false;
    if (cachedAt == null) return false;
    if (maxAge == null) return true;
    return DateTime.now().isBefore(cachedAt.add(maxAge!));
  }
}
