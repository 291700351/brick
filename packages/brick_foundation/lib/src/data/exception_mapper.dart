import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:brick_localization/brick_localization.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_exception.dart';

import 'err_code.dart';

/// 将常见 Dart、Flutter 和 Dio 异常映射为 [AppException]。
class ExceptionMapper {
  /// 映射异常并保留原始异常作为 cause。
  ///
  /// [stackTrace] 为捕获异常时的堆栈，可供映射和日志记录使用。
  static AppException map(Object e, StackTrace stackTrace) {
    if (e is AppException) {
      return e;
    }

    late AppException ex;
    // ========== Dio 网络系列 ==========
    if (e is DioException) {
      ex = _mapDio(e);
    }
    // ========== Socket / TLS / HTTPS 底层网络 ==========
    else if (e is SocketException) {
      ex = AppException.localized(
        ErrCode.netConnect,
        BrickMessage.networkConnection,
        cause: e,
      );
    } else if (e is TlsException) {
      ex = AppException.localized(
        ErrCode.tlsError,
        BrickMessage.tlsError,
        cause: e,
      );
    } else if (e is HandshakeException) {
      ex = AppException.localized(
        ErrCode.handshakeError,
        BrickMessage.handshakeError,
        cause: e,
      );
    } else if (e is TimeoutException) {
      ex = AppException.localized(
        ErrCode.timeout,
        BrickMessage.requestTimeout,
        cause: e,
      );
    }
    // ========== 数据解析、序列化 ==========
    else if (e is FormatException) {
      ex = AppException.localized(
        ErrCode.format,
        BrickMessage.formatError,
        cause: e,
      );
    } else if (e is JsonUnsupportedObjectError) {
      ex = AppException.localized(
        ErrCode.jsonSerialize,
        BrickMessage.jsonSerialization,
        cause: e,
      );
    }
    // ========== 文件IO 异常 ==========
    else if (e is FileSystemException) {
      ex = AppException.localized(
        ErrCode.fileIo,
        BrickMessage.fileIo,
        cause: e,
      );
    }
    // ========== Hive本地存储 ==========
    // ========== Dart 内置核心异常（运行时） ==========
    else if (e is ArgumentError) {
      if (e.message.toString().contains("AES")) {
        ex = AppException.localized(
          ErrCode.aes,
          BrickMessage.aesParameters,
          cause: e,
        );
      } else {
        ex = AppException.localized(
          ErrCode.arg,
          BrickMessage.invalidArgument,
          cause: e,
        );
      }
    } else if (e is StateError) {
      ex = AppException.localized(
        ErrCode.state,
        BrickMessage.invalidState,
        cause: e,
      );
    } else if (e is AssertionError) {
      ex = AppException.localized(
        ErrCode.assertError,
        BrickMessage.assertionFailed,
        cause: e,
      );
    } else if (e is TypeError) {
      ex = AppException.localized(
        ErrCode.type,
        BrickMessage.typeMismatch,
        cause: e,
      );
    } else if (e is NoSuchMethodError) {
      ex = AppException.localized(
        ErrCode.noMethod,
        BrickMessage.missingMethod,
        cause: e,
      );
    } else if (e is ConcurrentModificationError) {
      ex = AppException.localized(
        ErrCode.modify,
        BrickMessage.collectionModified,
        cause: e,
      );
    } else if (e is OutOfMemoryError) {
      ex = AppException.localized(
        ErrCode.oom,
        BrickMessage.outOfMemory,
        cause: e,
      );
    } else if (e is StackOverflowError) {
      ex = AppException.localized(
        ErrCode.stackOverflow,
        BrickMessage.stackOverflow,
        cause: e,
      );
    }
    // ========== Flutter 原生通道、平台异常 ==========
    else if (e is PlatformException) {
      final rawCode = int.tryParse(e.code) ?? -1;
      ex = AppException(
        rawCode,
        e.message ??
            BrickLocalizations.forLocale(null).text(BrickMessage.platformError),
        cause: e,
      );
    } else if (e is MissingPluginException) {
      ex = AppException.localized(
        ErrCode.missingPlugin,
        BrickMessage.missingPlugin,
        cause: e,
      );
    } else if (e is FlutterError) {
      ex = AppException.localized(
        ErrCode.flutterFrame,
        BrickMessage.flutterError,
        cause: e,
      );
    }
    // ========== Isolate 隔离线程 ==========
    else if (e is IsolateSpawnException) {
      ex = AppException.localized(
        ErrCode.isolate,
        BrickMessage.isolateError,
        cause: e,
      );
    }
    // ========== 兜底未知异常 ==========
    else {
      ex = AppException.localized(
        ErrCode.unknown,
        kDebugMode ? BrickMessage.unknownError : BrickMessage.operationFailed,
        cause: e,
        argument: kDebugMode ? e : null,
      );
    }

    // 可选埋点：日志上报
    // LogHelper.error(ex.msg, error: e, stackTrace: stackTrace);
    return ex;
  }

  static AppException _mapDio(DioException e) {
    final resp = e.response;
    final status = resp?.statusCode;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AppException.localized(
          ErrCode.timeout,
          BrickMessage.requestTimeoutNetwork,
          cause: e,
        );
      case DioExceptionType.connectionError:
        return AppException.localized(
          ErrCode.netConnect,
          BrickMessage.networkConnection,
          cause: e,
        );
      case DioExceptionType.badResponse:
        if (status == ErrCode.http401) {
          return AppException.localized(
            ErrCode.http401,
            BrickMessage.loginExpired,
            cause: e,
          );
        }
        if (status == ErrCode.http403) {
          return AppException.localized(
            ErrCode.http403,
            BrickMessage.permissionDenied,
            cause: e,
          );
        }
        if (status == ErrCode.http404) {
          return AppException.localized(
            ErrCode.http404,
            BrickMessage.endpointNotFound,
            cause: e,
          );
        }
        if (status != null && status >= 500) {
          return AppException.localized(
            status,
            BrickMessage.serverError,
            cause: e,
          );
        }
        return AppException.localized(
          status,
          BrickMessage.requestError,
          cause: e,
          argument: status,
        );
      case DioExceptionType.cancel:
        return AppException.localized(
          ErrCode.cancel,
          BrickMessage.requestCancelled,
          cause: e,
        );
      default:
        return AppException.localized(
          ErrCode.netHttp,
          BrickMessage.networkError,
          cause: e,
        );
    }
  }
}
