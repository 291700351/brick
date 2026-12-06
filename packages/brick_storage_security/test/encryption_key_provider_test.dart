import 'package:brick_storage_security/brick_storage_security.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProvidedEncryptionKeyProvider', () {
    test(
      'accepts arbitrary Unicode passwords without byte length limits',
      () async {
        final password = '任意🌱password-'.padRight(1024, 'x');
        final provider = ProvidedEncryptionKeyProvider(
          password,
          salt: 'stable-app-specific-salt',
        );

        expect(await provider.getPassword(), password);
        expect(provider.salt, 'stable-app-specific-salt');
      },
    );
  });
}
