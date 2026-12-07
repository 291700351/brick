import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';

/// Brick 内置文案的标识。
enum BrickMessage {
  /// 加载状态的默认提示。
  loading,

  /// 空数据状态的默认提示。
  empty,

  /// 默认加载失败提示。
  loadFailed,

  /// 重试按钮文本。
  retry,

  /// 未提供服务器消息时的默认错误。
  serverDataError,

  /// 默认客户端异常文本。
  clientError,

  /// 存储读取类型不匹配。
  sourceTypeMismatch,

  /// 无法连接服务器。
  networkConnection,

  /// TLS 证书校验失败。
  tlsError,

  /// SSL 握手失败。
  handshakeError,

  /// 请求超时。
  requestTimeout,

  /// 请求超时且需要检查网络。
  requestTimeoutNetwork,

  /// 数据格式解析失败。
  formatError,

  /// JSON 序列化失败。
  jsonSerialization,

  /// 文件读写失败。
  fileIo,

  /// AES 参数错误。
  aesParameters,

  /// 参数无效。
  invalidArgument,

  /// 操作状态无效。
  invalidState,

  /// 程序断言失败。
  assertionFailed,

  /// 类型转换失败。
  typeMismatch,

  /// 调用了不存在的方法。
  missingMethod,

  /// 遍历时集合被修改。
  collectionModified,

  /// 内存不足。
  outOfMemory,

  /// 调用栈溢出。
  stackOverflow,

  /// 平台调用失败。
  platformError,

  /// 原生插件未注册。
  missingPlugin,

  /// Flutter 框架错误。
  flutterError,

  /// Isolate 创建失败。
  isolateError,

  /// 调试模式下的未知错误。
  unknownError,

  /// 通用操作失败。
  operationFailed,

  /// 登录状态过期。
  loginExpired,

  /// 无访问权限。
  permissionDenied,

  /// 请求接口不存在。
  endpointNotFound,

  /// 服务器内部错误。
  serverError,

  /// HTTP 请求失败并带状态码。
  requestError,

  /// 请求已取消。
  requestCancelled,

  /// 通用网络请求失败。
  networkError,

  /// 未提供远端请求函数。
  missingRemote,

  /// 未提供本地数据函数。
  missingLocal,

  /// 本地缓存不可用且未提供远端请求。
  localCacheUnavailable,

  /// 远端请求失败且本地缓存不可用。
  missingRemoteAndLocal,

  /// 缓存策略已禁用。
  cacheDisabled,

  /// 缓存时间元数据读取失败。
  cacheTimestampReadFailed,

  /// 缺少缓存时间元数据。
  cacheTimestampMissing,

  /// 缓存已过期。
  cacheExpired,

  /// 指定类型的数据源未配置。
  sourceNotConfigured,

  /// 本地存储操作失败。
  storageOperationFailed,

  /// 分页参数无效。
  invalidPage,
}

/// Brick 提供的本地化文案及 Flutter 本地化代理。
///
/// 默认支持简体中文和英语。其他语言会暂时回退到简体中文，后续可在此扩展。
class BrickLocalizations {
  /// 创建指定 locale 的文案集合。
  const BrickLocalizations(this.locale);

  /// 文案对应的 locale。
  final Locale locale;

  /// 应用支持的 locale。
  static const supportedLocales = <Locale>[Locale('zh', 'CN'), Locale('en')];

  /// 可直接传给 `MaterialApp.localizationsDelegates` 的代理集合。
  static final localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  /// Brick 本地化代理。
  static const LocalizationsDelegate<BrickLocalizations> delegate =
      _BrickLocalizationsDelegate();

  /// 从 widget tree 获取当前 locale 的文案。
  static BrickLocalizations of(BuildContext context) =>
      Localizations.of<BrickLocalizations>(context, BrickLocalizations) ??
      const BrickLocalizations(Locale('zh', 'CN'));

  /// 根据 locale 创建文案集合；独立于 widget tree 时使用。
  static BrickLocalizations forLocale(Locale? locale) =>
      BrickLocalizations(locale ?? const Locale('zh', 'CN'));

  /// 获取指定文案。
  ///
  /// [argument] 用于包含动态值的消息，例如 HTTP 状态码或存储类型名称。
  String text(BrickMessage message, {Object? argument, Object? argument2}) {
    final isEnglish = locale.languageCode == 'en';
    final sourceName = switch (argument) {
      'KV' => isEnglish ? 'KV' : '键值存储',
      'Table' => isEnglish ? 'table' : '数据表',
      _ => argument,
    };
    return switch (message) {
      BrickMessage.loading => isEnglish ? 'Loading...' : '加载中...',
      BrickMessage.empty => isEnglish ? 'No data available' : '暂无数据',
      BrickMessage.loadFailed =>
        isEnglish ? 'Failed to load. Please try again.' : '加载失败，请稍后重试',
      BrickMessage.retry => isEnglish ? 'Retry' : '重试',
      BrickMessage.serverDataError =>
        isEnglish
            ? 'Invalid server response. Please refresh and try again.'
            : '服务器数据异常，请刷新重试',
      BrickMessage.clientError => isEnglish ? 'Client error' : '客户端异常',
      BrickMessage.networkConnection =>
        isEnglish
            ? 'Unable to connect to the server. Check your network.'
            : '无法连接服务器，请检查网络',
      BrickMessage.tlsError =>
        isEnglish
            ? 'Certificate validation failed during HTTPS negotiation.'
            : '证书校验失败，HTTPS 握手异常',
      BrickMessage.handshakeError =>
        isEnglish
            ? 'SSL handshake failed. The certificate is not trusted.'
            : 'SSL 握手失败，证书不可信',
      BrickMessage.requestTimeout =>
        isEnglish ? 'Request timed out. Please try again.' : '请求超时，请稍后重试',
      BrickMessage.requestTimeoutNetwork =>
        isEnglish ? 'Request timed out. Check your network.' : '请求超时，请检查网络',
      BrickMessage.formatError =>
        isEnglish ? 'Failed to parse data format.' : '数据格式解析失败',
      BrickMessage.jsonSerialization =>
        isEnglish
            ? 'JSON serialization failed for this object.'
            : 'JSON 序列化失败，对象无法转换为 JSON',
      BrickMessage.fileIo =>
        isEnglish ? 'File read or write failed.' : '文件读写失败',
      BrickMessage.aesParameters =>
        isEnglish ? 'Invalid AES encryption parameters.' : 'AES 加密参数错误',
      BrickMessage.invalidArgument => isEnglish ? 'Invalid argument.' : '参数非法',
      BrickMessage.invalidState =>
        isEnglish
            ? 'Operation is invalid in the current state.'
            : '对象状态错误，操作不合法',
      BrickMessage.assertionFailed =>
        isEnglish ? 'A program assertion failed.' : '程序断言失败',
      BrickMessage.typeMismatch =>
        isEnglish ? 'Type conversion failed.' : '类型转换错误',
      BrickMessage.sourceTypeMismatch =>
        isEnglish
            ? '$sourceName storage type does not match $argument2.'
            : '$sourceName 数据类型与 $argument2 不匹配',
      BrickMessage.missingMethod =>
        isEnglish ? 'A method that does not exist was called.' : '调用了不存在的方法',
      BrickMessage.collectionModified =>
        isEnglish
            ? 'A collection was modified while being iterated.'
            : '集合遍历过程中被修改',
      BrickMessage.outOfMemory => isEnglish ? 'Out of memory.' : '内存溢出',
      BrickMessage.stackOverflow =>
        isEnglish ? 'Stack overflow. Recursion may be too deep.' : '栈溢出，递归深度过大',
      BrickMessage.platformError =>
        isEnglish ? 'Platform operation failed.' : '平台调用异常',
      BrickMessage.missingPlugin =>
        isEnglish ? 'A native plugin is not registered.' : '原生插件未注册',
      BrickMessage.flutterError =>
        isEnglish
            ? 'A Flutter framework rendering error occurred.'
            : 'Flutter 框架渲染异常',
      BrickMessage.isolateError =>
        isEnglish ? 'Failed to create an isolate.' : 'Isolate 创建失败',
      BrickMessage.unknownError =>
        isEnglish
            ? 'Unknown error: ${argument ?? ''}'
            : '未知异常：${argument ?? ''}',
      BrickMessage.operationFailed =>
        isEnglish ? 'Operation failed. Please try again.' : '操作失败，请稍后重试',
      BrickMessage.loginExpired =>
        isEnglish
            ? 'Your session has expired. Please sign in again.'
            : '登录已失效，请重新登录',
      BrickMessage.permissionDenied =>
        isEnglish
            ? 'You do not have permission to access this resource.'
            : '无访问权限',
      BrickMessage.endpointNotFound =>
        isEnglish ? 'The requested endpoint was not found.' : '接口地址不存在',
      BrickMessage.serverError =>
        isEnglish ? 'Internal server error.' : '服务器内部错误',
      BrickMessage.requestError =>
        isEnglish ? 'Request failed ($argument).' : '请求异常[$argument]',
      BrickMessage.requestCancelled =>
        isEnglish ? 'Request was cancelled.' : '请求已取消',
      BrickMessage.networkError =>
        isEnglish ? 'Network request failed.' : '网络请求异常',
      BrickMessage.missingRemote =>
        isEnglish
            ? 'The required remote request was not provided.'
            : '缺少 remote 参数',
      BrickMessage.missingLocal =>
        isEnglish
            ? 'The required local provider was not provided.'
            : '缺少 local 参数',
      BrickMessage.localCacheUnavailable =>
        isEnglish
            ? 'Local cache is unavailable and no remote request was provided.'
            : '本地缓存失效，且未提供远程请求',
      BrickMessage.missingRemoteAndLocal =>
        isEnglish
            ? 'Remote request failed and no local cache is available.'
            : '远程请求数据失败，且未提供本地缓存数据',
      BrickMessage.cacheDisabled =>
        isEnglish ? 'Cache policy is disabled.' : '缓存策略已禁用',
      BrickMessage.cacheTimestampReadFailed =>
        isEnglish ? 'Failed to read cache expiration metadata.' : '读取缓存时间戳失败',
      BrickMessage.cacheTimestampMissing =>
        isEnglish ? 'Cache expiration metadata is missing.' : '缓存时间戳缺失',
      BrickMessage.cacheExpired =>
        isEnglish ? 'Cached data has expired.' : '缓存已过期',
      BrickMessage.sourceNotConfigured =>
        isEnglish
            ? '$sourceName data source is not configured.'
            : '$sourceName 数据源未配置',
      BrickMessage.storageOperationFailed =>
        isEnglish ? 'Local storage operation failed.' : '本地存储操作失败',
      BrickMessage.invalidPage =>
        isEnglish
            ? 'Invalid pagination: page and pageSize must be greater than 0.'
            : '分页参数无效：page 和 pageSize 必须大于 0',
    };
  }
}

class _BrickLocalizationsDelegate
    extends LocalizationsDelegate<BrickLocalizations> {
  const _BrickLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      const {'zh', 'en'}.contains(locale.languageCode);

  @override
  Future<BrickLocalizations> load(Locale locale) =>
      SynchronousFuture(BrickLocalizations(locale));

  @override
  bool shouldReload(_BrickLocalizationsDelegate old) => false;
}
