import 'package:brick_localization/brick_localization.dart';
import 'package:flutter/widgets.dart';

import 'app_exception.dart';
import 'result.dart';

/// 表示后端返回的带业务状态码、消息和数据的 API 响应。
class ApiResponse<T> implements ResultResponse<T> {
  final int? _code;

  /// 返回服务器状态码；未提供时使用 `-1000`。
  int get code => _code ?? -1000;
  final String? _msg;

  /// 返回服务器消息；未提供时使用默认异常提示。
  String get msg =>
      _msg ??
      BrickLocalizations.forLocale(null).text(BrickMessage.serverDataError);

  /// 响应携带的数据；数据可以为空。
  @override
  final T? data;

  /// 创建 API 响应。
  ///
  /// 成功状态码约定为 `0`。
  const ApiResponse(this._code, this._msg, this.data);

  /// 将响应转换为统一异常。
  @override
  AppException toException() => _msg == null
      ? AppException.localized(code, BrickMessage.serverDataError)
      : AppException(code, _msg);

  /// 返回当前 locale 对应的消息；服务器下发的消息原样保留。
  String messageFor(Locale locale) =>
      _msg ??
      BrickLocalizations.forLocale(locale).text(BrickMessage.serverDataError);

  /// 当前响应是否成功（服务器状态码为 `0`）。
  bool get isSuccess => _code == 0;

  /// 将响应转换为统一的 [Result]。
  Result<T> toResult() {
    if (isSuccess) {
      return Result.success(this);
    } else {
      return Result.fail(this);
    }
  }

  /// json 反序列化，适配 retrofit
  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic json)? fromData,
  ) {
    final code = json['code'] as int?;
    final msg = json['msg'] as String?;
    dynamic rawData = json['data'];
    T? dataValue;
    if (rawData != null && fromData != null) {
      dataValue = fromData(rawData);
    }
    return ApiResponse<T>(code, msg, dataValue);
  }

  /// 序列化
  Map<String, dynamic> toJson({dynamic Function(T? data)? toData}) {
    return {
      'code': _code,
      'msg': _msg,
      'data': toData != null ? toData(data) : data,
    };
  }
}
