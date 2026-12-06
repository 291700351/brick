import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

///平台兼容 的 adapter
HttpClientAdapter createDioAdapter({bool ignoreSsl = false, String? proxy}) {
  // web下 ignoreSsl、proxy 不生效，由浏览器控制
  return BrowserHttpClientAdapter();
}
