import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/security/cache_cipher.dart';
import '../dtos/transaction_dto.dart';

/// O que foi gravado na última sincronização bem-sucedida.
final class CachedTransactions {
  const CachedTransactions({required this.items, required this.syncedAt});

  final List<TransactionDto> items;

  /// Instante UTC.
  final DateTime syncedAt;
}

abstract interface class TransactionLocalDataSource {
  /// `null` quando não há cache ou ele está ilegível.
  Future<CachedTransactions?> read();

  Future<void> write(CachedTransactions cache);
}

/// Guarda o JSON cru do backend, cifrado: na leitura ele passa pelo mesmo
/// mapper que valida a resposta do servidor.
final class SharedPreferencesTransactionCache
    implements TransactionLocalDataSource {
  SharedPreferencesTransactionCache(this._preferences, this._cipher);

  static const key = 'transactions_cache_v2';

  /// Versão antiga, em texto puro. Apagada no primeiro acesso.
  static const legacyKey = 'transactions_cache_v1';

  final SharedPreferences _preferences;
  final CacheCipher _cipher;

  @override
  Future<CachedTransactions?> read() async {
    await _dropLegacy();
    final sealed = _preferences.getString(key);
    if (sealed == null) return null;
    final raw = await _cipher.open(sealed);
    if (raw == null) return _discard();
    try {
      final json = jsonDecode(raw);
      if (json case <String, Object?>{'synced_at': final String syncedAt}) {
        final instant = DateTime.tryParse(syncedAt);
        if (instant != null && instant.isUtc) {
          final page = TransactionPageDto.fromJson({
            ...json,
            'next_cursor': null,
          });
          return CachedTransactions(items: page.items, syncedAt: instant);
        }
      }
    } on FormatException {
      // Cai no descarte abaixo.
    }
    return _discard();
  }

  @override
  Future<void> write(CachedTransactions cache) async {
    final raw = jsonEncode({
      'synced_at': cache.syncedAt.toUtc().toIso8601String(),
      'data': [for (final item in cache.items) item.toJson()],
    });
    await _preferences.setString(key, await _cipher.seal(raw));
    await _dropLegacy();
  }

  Future<void> _dropLegacy() async {
    if (_preferences.containsKey(legacyKey)) {
      await _preferences.remove(legacyKey);
    }
  }

  Future<CachedTransactions?> _discard() async {
    await _preferences.remove(key);
    return null;
  }
}
