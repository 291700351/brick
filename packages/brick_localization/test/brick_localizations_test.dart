import 'package:brick_localization/brick_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BrickLocalizations', () {
    test('provides English and Simplified Chinese text', () {
      expect(
        BrickLocalizations.forLocale(const Locale('en')).text(BrickMessage.retry),
        'Retry',
      );
      expect(
        BrickLocalizations.forLocale(
          const Locale('zh', 'CN'),
        ).text(BrickMessage.retry),
        '重试',
      );
    });

    test('falls back to Simplified Chinese for unsupported locales', () {
      expect(
        BrickLocalizations.forLocale(
          const Locale('fr'),
        ).text(BrickMessage.retry),
        '重试',
      );
    });
  });
}
