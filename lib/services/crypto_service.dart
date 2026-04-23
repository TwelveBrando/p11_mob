import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';

class EncryptedPayload {
  final String cipherText;
  final String ivBase64;

  const EncryptedPayload({
    required this.cipherText,
    required this.ivBase64,
  });
}

class CryptoService {
  // Demo secret for coursework. For production, move key handling to secure KMS.
  static const String _appSecret = 'pra11_super_secret_for_aes_key_derivation';
  final Random _random = Random.secure();

  EncryptedPayload encryptMessage({
    required String plainText,
    required String chatId,
  }) {
    final key = _deriveKey(chatId);
    final ivBytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final iv = IV(Uint8List.fromList(ivBytes));
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc, padding: 'PKCS7'));
    final encrypted = encrypter.encrypt(plainText, iv: iv);

    return EncryptedPayload(
      cipherText: encrypted.base64,
      ivBase64: base64Encode(ivBytes),
    );
  }

  String decryptMessage({
    required String cipherText,
    required String ivBase64,
    required String chatId,
  }) {
    try {
      final key = _deriveKey(chatId);
      final ivBytes = base64Decode(ivBase64);
      final iv = IV(ivBytes);
      final encrypter = Encrypter(AES(key, mode: AESMode.cbc, padding: 'PKCS7'));
      return encrypter.decrypt64(cipherText, iv: iv);
    } catch (_) {
      return '[message decode error]';
    }
  }

  Key _deriveKey(String chatId) {
    final digest = sha256.convert(utf8.encode('$_appSecret::$chatId')).bytes;
    return Key(Uint8List.fromList(digest));
  }
}
