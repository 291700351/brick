import 'package:brick_repository/brick_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CachePolicy', () {
    test('expired entries are not accepted', () {
      const policy = CachePolicy(maxAge: Duration(milliseconds: 1));
      final old = DateTime.now().subtract(const Duration(seconds: 1));
      expect(policy.shouldUseCache(old), isFalse);
    });

    test('disabled cache policy never accepts stored data', () {
      const policy = CachePolicy(enabled: false);
      expect(policy.shouldUseCache(DateTime.now()), isFalse);
    });
  });

  test('remote-only maps thrown request exceptions', () async {
    final result = await const RemoteOnlyFetchStrategy<String>().execute(
      remote: () async => throw StateError('offline'),
    );

    expect(result.isFailed, isTrue);
  });

  test(
    'remote-first falls back to local after thrown remote exception',
    () async {
      final result = await const RemoteFirstFetchStrategy<String>().execute(
        remote: () async => throw StateError('offline'),
        local: () async => Result.successValue('cached'),
      );

      expect(result.isSuccess, isTrue);
      expect(result.data, 'cached');
    },
  );

  test('repository remote-only maps thrown request exceptions', () async {
    final repository = Repository();
    final result = await repository.remoteOnly<String>(
      () async => throw StateError('offline'),
    );

    expect(result.isFailed, isTrue);
  });

  test('table page rejects invalid parameters', () async {
    final repository = Repository();
    final result = await repository.tableFindPage<String>(
      page: 0,
      pageSize: 20,
    );

    expect(result.isFailed, isTrue);
  });

  test('repository close is idempotent', () async {
    final repository = Repository();

    await repository.close();
    await repository.close();

    expect(repository.isClosed, isTrue);
  });

  test('repository rejects operations after close', () async {
    final repository = Repository();
    await repository.close();

    await expectLater(
      repository.tableFindAll<String>(),
      throwsA(isA<StateError>()),
    );
  });
}
