import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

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

/// Guarda o JSON cru do backend: na leitura ele passa pelo mesmo mapper que
/// valida a resposta do servidor.
final class SharedPreferencesTransactionCache
    implements TransactionLocalDataSource {
  SharedPreferencesTransactionCache(this._preferences);

  static const _key = 'transactions_cache_v1';

  final SharedPreferences _preferences;

  @override
  Future<CachedTransactions?> read() async {
    final raw = _preferences.getString(_key);
    if (raw == null) return null;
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
    await _preferences.setString(_key, raw);
  }

  Future<CachedTransactions?> _discard() async {
    await _preferences.remove(_key);
    return null;
  }
}
