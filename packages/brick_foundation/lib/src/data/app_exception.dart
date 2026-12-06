import 'package:brick_localization/brick_localization.dart';
import 'package:flutter/widgets.dart';

/// Brick 内统一使用的业务异常，包含错误码、提示信息和原始异常。
class AppException implements Exception {
  /// 业务或平台错误码。
  final int? code;

  /// 面向调用方或界面展示的错误信息。
  final String? msg;

  /// 导致此异常的原始对象（如有）。
  final Object? cause;

  /// 可由当前 locale 延迟解析的 Brick 内置文案标识。
  final BrickMessage? localizationKey;

  /// 本地化文案所需的动态参数。
  final Object? messageArgument;

  /// 本地化文案所需的第二个动态参数。
  final Object? messageArgument2;

  /// 创建统一异常。
  const AppException(
    this.code,
    this.msg, {
    this.cause,
    this.localizationKey,
    this.messageArgument,
    this.messageArgument2,
  });

  /// 创建可根据应用 locale 显示的 Brick 内置异常。
  factory AppException.localized(
    int? code,
    BrickMessage message, {
    Object? cause,
    Object? argument,
    Object? argument2,
  }) {
    return AppException(
      code,
      BrickLocalizations.forLocale(
        const Locale('zh', 'CN'),
      ).text(message, argument: argument, argument2: argument2),
      cause: cause,
      localizationKey: message,
      messageArgument: argument,
      messageArgument2: argument2,
    );
  }

  /// 返回 [locale] 对应的错误提示。
  ///
  /// 服务端或调用方传入的自定义 [msg] 不会被替换。
  String? messageFor(Locale locale) {
    final key = localizationKey;
    if (key == null) return msg;
    final argument = messageArgument;
    return BrickLocalizations.forLocale(locale).text(
      key,
      argument: argument,
      argument2: messageArgument2,
    );
  }

  /// 返回包含提示及原始原因的可读字符串。
  @override
  String toString() =>
      (cause != null ? '$msg | cause:$cause' : msg) ??
      BrickLocalizations.forLocale(null).text(BrickMessage.clientError);
}
