import 'package:extrato_financeiro/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:extrato_financeiro/features/transactions/data/dtos/transaction_dto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _dto = TransactionDto(
  id: 'tx_1',
  description: 'Mercado',
  amount: 1234,
  direction: 'debit',
  status: 'settled',
  createdAt: '2026-11-20T12:00:00.000Z',
  metadata: {'channel': 'pix'},
);

void main() {
  Future<SharedPreferencesTransactionCache> cache([
    Map<String, Object> inicial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(inicial);
    return SharedPreferencesTransactionCache(
      await SharedPreferences.getInstance(),
    );
  }

  test('sem nada gravado devolve null', () async {
    expect(await (await cache()).read(), isNull);
  });

  test('grava e lê de volta os mesmos dados', () async {
    final c = await cache();
    final syncedAt = DateTime.utc(2026, 11, 28, 14, 32);

    await c.write(CachedTransactions(items: const [_dto], syncedAt: syncedAt));
    final lido = (await c.read())!;

    expect(lido.syncedAt, syncedAt);
    expect(lido.items.single.toJson(), _dto.toJson());
  });

  test('JSON corrompido é descartado e apagado', () async {
    final c = await cache({'transactions_cache_v1': '{quebrado'});

    expect(await c.read(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('transactions_cache_v1'), isFalse);
  });

  test('data de sincronização sem fuso é descartada', () async {
    final c = await cache({
      'transactions_cache_v1': '{"synced_at":"2026-11-28T10:00:00","data":[]}',
    });

    expect(await c.read(), isNull);
  });

  test('item com tipo errado é descartado', () async {
    final c = await cache({
      'transactions_cache_v1':
          '{"synced_at":"2026-11-28T10:00:00Z","data":[{"id":1}]}',
    });

    expect(await c.read(), isNull);
  });
}
