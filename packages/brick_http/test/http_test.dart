import 'package:brick_http/brick_http.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HttpBuilder configures Dio and clones its options', () {
    final builder = HttpBuilder()
      ..baseUrl('https://api.example.com')
      ..header('X-App', 'brick');
    final dio = builder.build();
    HttpHelper.init(builder);
    final clone = HttpHelper.newDio((copy) {
      copy.header('X-Request', 'custom');
    });

    expect(dio.options.baseUrl, 'https://api.example.com');
    expect(clone.options.baseUrl, 'https://api.example.com');
    expect(clone.options.headers['X-App'], 'brick');
    expect(clone.options.headers['X-Request'], 'custom');
    dio.close();
    HttpHelper.dispose();
  });
}
