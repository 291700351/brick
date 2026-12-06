import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'encryption_key_provider.dart';

const int _derivedKeyLength = 32;
const int _pbkdf2Iterations = 120000;

/// 使用 PBKDF2-HMAC-SHA256 从 [provider] 的口令派生 256 位加密密钥。
///
/// 相同口令和 salt 始终产生相同密钥；必须保持 salt 稳定，才能读取已有加密数据。
Future<Uint8List> deriveEncryptionKey(EncryptionKeyProvider provider) async {
  final password = await provider.getPassword();
  final hmac = Hmac(sha256, utf8.encode(password));
  final salt = utf8.encode(provider.salt);
  final block = Uint8List(salt.length + 4)..setRange(0, salt.length, salt);
  block[block.length - 1] = 1;

  var u = hmac.convert(block).bytes;
  final derived = Uint8List.fromList(u);
  for (var iteration = 1; iteration < _pbkdf2Iterations; iteration++) {
    u = hmac.convert(u).bytes;
    for (var byteIndex = 0; byteIndex < _derivedKeyLength; byteIndex++) {
      derived[byteIndex] ^= u[byteIndex];
    }
  }

  return derived;
}
