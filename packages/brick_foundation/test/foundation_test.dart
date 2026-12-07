import 'package:brick_foundation/brick_foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('wraps successful API responses and failures', () {
      final success = const ApiResponse<String>(0, 'ok', 'value').toResult();
      expect(success.isSuccess, isTrue);
      expect(success.data, 'value');

      final failure = const ApiResponse<String>(
        400,
        'bad request',
        null,
      ).toResult();
      expect(failure.isFailed, isTrue);
      expect(failure.error?.code, 400);
    });
  });

  group('ExceptionMapper', () {
    test('maps Dio timeout errors', () {
      final error = ExceptionMapper.map(
        DioException(
          requestOptions: RequestOptions(path: '/'),
          type: DioExceptionType.connectionTimeout,
        ),
        StackTrace.current,
      );

      expect(error.code, ErrCode.timeout);
      expect(
        error.messageFor(const Locale('en')),
        'Request timed out. Check your network.',
      );
    });
  });

  test(
    'localized API fallback changes with locale but preserves server text',
    () {
      final fallback = const ApiResponse<String>(500, null, null).toException();
      expect(
        fallback.messageFor(const Locale('en')),
        'Invalid server response. Please refresh and try again.',
      );

      final serverMessage = const ApiResponse<String>(
        400,
        'server message',
        null,
      ).toException();
      expect(serverMessage.messageFor(const Locale('en')), 'server message');
    },
  );
}
