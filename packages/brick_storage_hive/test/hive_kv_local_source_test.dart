import 'dart:io';

import 'package:brick_storage_hive/brick_storage_hive.dart';
import 'package:brick_storage_security/brick_storage_security.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HiveKVLocalSource', () {
    late Directory directory;
    late ProvidedEncryptionKeyProvider keyProvider;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('brick-storage-hive-');
      await BrickHive.initialize(path: directory.path);
      keyProvider = ProvidedEncryptionKeyProvider(
        '一个任意长度的用户密码🔐 that is not limited to 32 bytes',
      );
    });

    tearDown(() async {
      await BrickHive.close();
      await directory.delete(recursive: true);
    });

    test('persists encrypted values and supports KV operations', () async {
      const boxName = 'encrypted-settings';
      final source = await HiveKVLocalSource.openEncrypted(
        boxName: boxName,
        keyProvider: keyProvider,
      );

      expect((await source.save('token', 'secret-value')).data, isTrue);
      expect((await source.get<String>('token')).data, 'secret-value');
      expect((await source.save('retry-count', 3)).data, isTrue);
      expect((await source.get<int>('retry-count')).data, 3);
      expect((await source.get<String>('retry-count')).isFailure, isTrue);
      expect((await source.setTs('token::ts', 1234)).data, isTrue);
      final path = source.box.path!;
      await source.close();
      expect(Hive.isBoxOpen(boxName), isFalse);
      await source.close();

      final contents = await File(path).readAsBytes();
      expect(String.fromCharCodes(contents), isNot(contains('secret-value')));

      final reopened = await HiveKVLocalSource.openEncrypted(
        boxName: boxName,
        keyProvider: keyProvider,
      );
      expect((await reopened.get<String>('token')).data, 'secret-value');
      expect((await reopened.get<int>('retry-count')).data, 3);
      expect((await reopened.getTs('token::ts')).data, 1234);
      await reopened.close();
      expect(Hive.isBoxOpen(boxName), isFalse);
    });

    test('closing a source does not close a borrowed box', () async {
      const boxName = 'borrowed-settings';
      final source = await HiveKVLocalSource.open(boxName: boxName);

      await source.close();
      expect(Hive.isBoxOpen(boxName), isTrue);
    });
  });
}
