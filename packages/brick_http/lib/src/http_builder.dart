import 'package:dio/dio.dart';

import 'dio_adapter_io.dart'
    if (dart.library.js_interop) 'dio_adapter_browser.dart';

/// 使用链式配置构建 [Dio] HTTP 客户端。
class HttpBuilder {
  String? _baseUrl;
  Duration _connectTimeout = const Duration(milliseconds: 15000);
  Duration _sendTimeout = const Duration(milliseconds: 15000);
  Duration _receiveTimeout = const Duration(milliseconds: 15000);
  final Map<String, dynamic> _headers = {};
  final List<Interceptor> _interceptors = [];
  bool Function(int? statusCode)? _validateStatus;
  int? _maxRedirects;
  bool _followRedirects = true;
  bool _persistentConnection = true;
  ResponseType _responseType = ResponseType.json;
  String? _proxy;
  bool _ignoreSsl = false;

  /// 创建使用默认超时和 JSON 响应类型的构建器。
  HttpBuilder();

  /// 返回已配置的基础 URL。
  String? get getBaseUrl => _baseUrl;

  /// 返回已配置的代理地址。
  String? get getProxy => _proxy;

  /// 是否跳过 TLS 证书验证。
  bool get isIgnoreSsl => _ignoreSsl;

  /// 设置请求基础 URL。
  HttpBuilder baseUrl(String url) {
    _baseUrl = url;
    return this;
  }

  /// 设置建立连接的超时时间。
  HttpBuilder connectTimeout(Duration duration) {
    _connectTimeout = duration;
    return this;
  }

  /// 设置发送请求数据的超时时间。
  HttpBuilder sendTimeout(Duration duration) {
    _sendTimeout = duration;
    return this;
  }

  /// 设置接收响应数据的超时时间。
  HttpBuilder receiveTimeout(Duration duration) {
    _receiveTimeout = duration;
    return this;
  }

  /// 添加或覆盖单个默认请求头。
  HttpBuilder header(String key, dynamic value) {
    _headers[key] = value;
    return this;
  }

  /// 添加或覆盖多个默认请求头。
  HttpBuilder headers(Map<String, dynamic> map) {
    _headers.addAll(map);
    return this;
  }

  /// 删除指定默认请求头。
  HttpBuilder removeHeader(String key) {
    _headers.remove(key);
    return this;
  }

  /// 清空所有默认请求头。
  HttpBuilder clearHeaders() {
    _headers.clear();
    return this;
  }

  /// 移除指定拦截器实例。
  HttpBuilder removeInterceptor(Interceptor interceptor) {
    _interceptors.remove(interceptor);
    return this;
  }

  /// 清空所有拦截器。
  HttpBuilder clearInterceptors() {
    _interceptors.clear();
    return this;
  }

  /// 按添加顺序注册 Dio 拦截器。
  HttpBuilder addInterceptor(Interceptor interceptor) {
    _interceptors.add(interceptor);
    return this;
  }

  /// 设置响应状态码校验函数。
  HttpBuilder validateStatus(bool Function(int? statusCode) fn) {
    _validateStatus = fn;
    return this;
  }

  /// 设置是否自动跟随重定向。
  HttpBuilder followRedirects(bool enable) {
    _followRedirects = enable;
    return this;
  }

  /// 设置允许跟随的最大重定向次数。
  HttpBuilder maxRedirects(int count) {
    _maxRedirects = count;
    return this;
  }

  /// 设置是否复用底层 HTTP 连接。
  HttpBuilder persistentConnection(bool enable) {
    _persistentConnection = enable;
    return this;
  }

  /// 设置默认响应解析类型。
  HttpBuilder responseType(ResponseType type) {
    _responseType = type;
    return this;
  }

  /// 设置 HTTP 代理地址，格式为 `host:port`。
  HttpBuilder proxy(String? proxyAddr) {
    _proxy = proxyAddr;
    return this;
  }

  /// 设置是否接受无效 TLS 证书。
  ///
  /// 仅建议在受控的开发环境中启用；生产环境应保持关闭。
  HttpBuilder ignoreSsl(bool ignore) {
    _ignoreSsl = ignore;
    return this;
  }

  /// 创建当前配置的独立副本。
  HttpBuilder clone() {
    final copied = HttpBuilder()
      .._baseUrl = _baseUrl
      .._connectTimeout = _connectTimeout
      .._sendTimeout = _sendTimeout
      .._receiveTimeout = _receiveTimeout
      .._headers.addAll(_headers)
      .._interceptors.addAll(_interceptors)
      .._validateStatus = _validateStatus
      .._maxRedirects = _maxRedirects
      .._followRedirects = _followRedirects
      .._persistentConnection = _persistentConnection
      .._responseType = _responseType
      .._proxy = _proxy
      .._ignoreSsl = _ignoreSsl;
    return copied;
  }

  /// 根据当前配置创建并返回 Dio 实例。
  Dio build() {
    final options = BaseOptions(
      baseUrl: _baseUrl ?? "",
      connectTimeout: _connectTimeout,
      sendTimeout: _sendTimeout,
      receiveTimeout: _receiveTimeout,
      headers: Map<String, dynamic>.from(_headers),
      validateStatus: _validateStatus,
      followRedirects: _followRedirects,
      maxRedirects: _maxRedirects,
      persistentConnection: _persistentConnection,
      responseType: _responseType,
    );
    final dio = Dio(options);

    dio.httpClientAdapter = createDioAdapter(
      ignoreSsl: _ignoreSsl,
      proxy: _proxy,
    );

    dio.interceptors.addAll(_interceptors);
    return dio;
  }
}
