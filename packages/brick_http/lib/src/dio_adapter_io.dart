import 'dart:io';

import 'package:dio/io.dart';
import 'package:dio/dio.dart';

///平台兼容 的 adapter
HttpClientAdapter createDioAdapter({bool ignoreSsl = false, String? proxy}) {
  return IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();
      if (ignoreSsl) {
        client.badCertificateCallback = (cert, host, port) => true;
      }
      if (proxy != null && proxy.isNotEmpty) {
        final parts = proxy.split(":");
        if (parts.length == 2) {
          client.findProxy = (uri) {
            return "PROXY ${parts[0]}:${parts[1]}";
          };
        }
      }
      return client;
    },
  );
}
