import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Onde a chave do cache fica: Keystore no Android, Keychain no iOS.
abstract interface class KeyStore {
  Future<String?> read(String name);

  Future<void> write(String name, String value);
}

final class SecureStorageKeyStore implements KeyStore {
  const SecureStorageKeyStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String name) => _storage.read(key: name);

  @override
  Future<void> write(String name, String value) =>
      _storage.write(key: name, value: value);
}

abstract interface class CacheCipher {
  Future<String> seal(String plain);

  /// `null` se o conteúdo foi alterado, veio de outra chave ou está ilegível.
  Future<String?> open(String sealed);
}

/// AES-256-GCM: cifra e autentica. A chave é gerada no primeiro uso e nunca
/// sai do armazenamento seguro; o texto cifrado pode ir para SharedPreferences.
final class AesGcmCacheCipher implements CacheCipher {
  AesGcmCacheCipher(this._keys);

  static const keyName = 'transactions_cache_key_v1';
  static const _nonceLength = 12;
  static const _macLength = 16;

  final KeyStore _keys;
  final _algorithm = AesGcm.with256bits();
  Future<SecretKey>? _key;

  @override
  Future<String> seal(String plain) async {
    final box = await _algorithm.encryptString(
      plain,
      secretKey: await _secretKey(),
    );
    return base64Encode(box.concatenation());
  }

  @override
  Future<String?> open(String sealed) async {
    try {
      final bytes = base64Decode(sealed);
      if (bytes.length < _nonceLength + _macLength) return null;
      final box = SecretBox.fromConcatenation(
        bytes,
        nonceLength: _nonceLength,
        macLength: _macLength,
      );
      return await _algorithm.decryptString(box, secretKey: await _secretKey());
    } on FormatException {
      return null;
    } on SecretBoxAuthenticationError {
      return null;
    }
  }

  Future<SecretKey> _secretKey() async {
    try {
      return await (_key ??= _loadOrCreateKey());
    } on Exception {
      _key = null;
      rethrow;
    }
  }

  Future<SecretKey> _loadOrCreateKey() async {
    final stored = await _keys.read(keyName);
    if (stored != null) {
      try {
        final bytes = base64Decode(stored);
        if (bytes.length == 32) return SecretKey(bytes);
      } on FormatException {
        // Chave ilegível: gera outra; o cache antigo vira lixo e é descartado.
      }
    }
    final key = await _algorithm.newSecretKey();
    await _keys.write(keyName, base64Encode(await key.extractBytes()));
    return key;
  }
}
