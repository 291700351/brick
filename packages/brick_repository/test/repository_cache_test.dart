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
}
