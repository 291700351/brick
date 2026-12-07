import 'package:brick_foundation/brick_foundation.dart';
import 'package:brick_repository/brick_repository.dart';
import 'package:brick_storage_security/brick_storage_security.dart';

import 'package:hive/hive.dart';

/// 基于 Hive box 的 [KVLocalSource] 实现。
///
/// 传入的 box 必须已打开，并支持编码后的值和整数过期时间戳。写入自定义 Hive
/// 类型前应注册相应 adapter。请为此数据源使用独立 box，因为 [clear] 会清除
/// box 中的所有条目。
class HiveKVLocalSource extends KVLocalSource {
  /// 此数据源使用的已打开 Hive box。
  final Box<dynamic> box;

  /// 关闭此数据源时是否同时关闭 [box]。
  ///
  /// 由构造参数注入的 box 默认由调用方管理；[openEncrypted] 创建的 box
  /// 则由此数据源负责关闭。
  final bool ownsBox;

  /// 将业务值编码为 Hive 可存储对象的函数。
  ///
  /// 同一 source 可存储多种值，此函数接收 `Object?`，可按运行时类型分派。
  final Object? Function(Object? value) encode;

  /// 将 Hive 对象解码为业务值的函数。
  ///
  /// 返回值会由 `get<T>` / `getAll<T>` 按调用方请求类型校验。
  final Object? Function(Object? value) decode;

  /// 使用已打开的 [box] 创建数据源。
  ///
  /// 若业务对象不适合直接存入 Hive，可提供 [encode] 和 [decode] 转换函数。
  HiveKVLocalSource._({
    required this.box,
    this.ownsBox = false,
    Object? Function(Object? value)? encode,
    Object? Function(Object? value)? decode,
  }) : encode = encode ?? _identityEncode,
       decode = decode ?? _identityDecode;

  /// 使用调用方管理的已打开 [box] 创建数据源。
  ///
  /// 默认不会关闭外部 box；可通过 [ownsBox] 让数据源负责关闭。
  factory HiveKVLocalSource.fromBox(
    Box<dynamic> box, {
    bool ownsBox = false,
    Object? Function(Object? value)? encode,
    Object? Function(Object? value)? decode,
  }) {
    return HiveKVLocalSource._(
      box: box,
      ownsBox: ownsBox,
      encode: encode,
      decode: decode,
    );
  }

  bool _isClosed = false;

  void _ensureOpen() {
    if (_isClosed) throw StateError('HiveKVLocalSource is closed.');
  }

  /// 打开非加密 Hive box。
  ///
  /// 调用前需先执行 [BrickHive.initialize]。可通过 [path] 指定 box 文件目录，
  /// 并通过 [encode]、[decode] 配置业务对象转换。
  static Future<HiveKVLocalSource> open({
    required String boxName,
    String? path,
    Object? Function(Object? value)? encode,
    Object? Function(Object? value)? decode,
  }) async {
    final box = await Hive.openBox<dynamic>(
      boxName,
      crashRecovery: false,
      path: path,
    );
    return HiveKVLocalSource._(
      box: box,
      ownsBox: true,
      encode: encode,
      decode: decode,
    );
  }

  /// 使用 [keyProvider] 派生的密钥打开加密 Hive box。
  ///
  /// 调用前需先执行 [BrickHive.initialize]。可通过 [path] 指定 box 文件目录，
  /// 并通过 [encode]、[decode] 配置业务对象转换。
  static Future<HiveKVLocalSource> openEncrypted({
    required String boxName,
    required EncryptionKeyProvider keyProvider,
    String? path,
    Object? Function(Object? value)? encode,
    Object? Function(Object? value)? decode,
  }) async {
    final key = await deriveEncryptionKey(keyProvider);
    final box = await Hive.openBox<dynamic>(
      boxName,
      encryptionCipher: HiveAesCipher(key),
      crashRecovery: false,
      path: path,
    );
    return HiveKVLocalSource._(
      box: box,
      ownsBox: true,
      encode: encode,
      decode: decode,
    );
  }

  /// 关闭此数据源拥有的 box；重复调用不会重复关闭。
  ///
  /// 如果 box 是通过构造函数传入且 [ownsBox] 为 `false`，此方法不会关闭它。
  @override
  Future<void> close() async {
    if (!ownsBox || _isClosed) return;
    _isClosed = true;
    if (Hive.isBoxOpen(box.name)) {
      await box.close();
    }
  }

  @override
  Future<Result<T?>> get<T>(String key) async {
    _ensureOpen();
    try {
      final value = box.get(key);
      final decodedValue = value == null ? null : decode(value);
      if (decodedValue != null && decodedValue is! T) {
        throw FormatException(
          'Hive value type ${decodedValue.runtimeType} does not match $T.',
        );
      }
      return Result.successValue(decodedValue as T?);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> containsKey(String key) async {
    _ensureOpen();
    try {
      return Result.successValue(box.containsKey(key));
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<Map<String, T?>>> getAll<T>(Iterable<String> keys) async {
    _ensureOpen();
    try {
      final values = <String, T?>{};
      for (final key in keys) {
        final value = box.get(key);
        final decodedValue = value == null ? null : decode(value);
        if (decodedValue != null && decodedValue is! T) {
          throw FormatException(
            'Hive value type ${decodedValue.runtimeType} does not match $T.',
          );
        }
        values[key] = decodedValue as T?;
      }
      return Result.successValue(Map.unmodifiable(values));
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> save<T>(String key, T data) async {
    _ensureOpen();
    try {
      await box.put(key, encode(data));
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> saveAll<T>(Map<String, T> values) async {
    _ensureOpen();
    try {
      await box.putAll(
        values.map((key, value) => MapEntry(key, encode(value))),
      );
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> delete(String key) async {
    _ensureOpen();
    try {
      await box.delete(key);
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<int?>> getTs(String tsKey) async {
    _ensureOpen();
    try {
      final value = box.get(tsKey);
      if (value == null) return Result.successValue(null);
      if (value is! int) {
        throw FormatException('Hive timestamp "$tsKey" is not an integer.');
      }
      return Result.successValue(value);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> setTs(String tsKey, int timestampMs) async {
    _ensureOpen();
    try {
      await box.put(tsKey, timestampMs);
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> deleteTs(String tsKey) async {
    _ensureOpen();
    try {
      await box.delete(tsKey);
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> deleteWithTs(String key) async {
    _ensureOpen();
    try {
      await box.deleteAll([key, '$key::ts']);
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<bool>> clear() async {
    _ensureOpen();
    try {
      await box.clear();
      return Result.successValue(true);
    } catch (error, stackTrace) {
      return Result.failRaw(ExceptionMapper.map(error, stackTrace));
    }
  }
}

Object? _identityEncode(Object? value) => value;

Object? _identityDecode(Object? value) => value;
