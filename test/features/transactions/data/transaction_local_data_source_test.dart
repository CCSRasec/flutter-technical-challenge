import 'package:extrato_financeiro/core/security/cache_cipher.dart';
import 'package:extrato_financeiro/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:extrato_financeiro/features/transactions/data/dtos/transaction_dto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/fakes.dart';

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
  late AesGcmCacheCipher cipher;

  setUp(() => cipher = AesGcmCacheCipher(MemoryKeyStore()));

  Future<SharedPreferencesTransactionCache> cache([
    Map<String, Object> inicial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(inicial);
    return SharedPreferencesTransactionCache(
      await SharedPreferences.getInstance(),
      cipher,
    );
  }

  /// Grava [raw] cifrado, como se outra versão do app tivesse escrito.
  Future<SharedPreferencesTransactionCache> comConteudo(String raw) async =>
      cache({SharedPreferencesTransactionCache.key: await cipher.seal(raw)});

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

  test('o que fica no disco não expõe descrição nem valores', () async {
    final c = await cache();
    await c.write(
      CachedTransactions(
        items: const [_dto],
        syncedAt: DateTime.utc(2026, 11, 28),
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    final gravado = prefs.getString(SharedPreferencesTransactionCache.key)!;
    expect(gravado, isNot(contains('Mercado')));
    expect(gravado, isNot(contains('1234')));
  });

  test('cache adulterado é descartado e apagado', () async {
    final c = await cache({SharedPreferencesTransactionCache.key: 'AAAA'});

    expect(await c.read(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SharedPreferencesTransactionCache.key), isFalse);
  });

  test('cache da versão em texto puro é apagado sem ser lido', () async {
    final c = await cache({
      SharedPreferencesTransactionCache.legacyKey:
          '{"synced_at":"2026-11-28T10:00:00Z","data":[]}',
    });

    expect(await c.read(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.containsKey(SharedPreferencesTransactionCache.legacyKey),
      isFalse,
    );
  });

  test('JSON corrompido é descartado e apagado', () async {
    final c = await comConteudo('{quebrado');

    expect(await c.read(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SharedPreferencesTransactionCache.key), isFalse);
  });

  test('data de sincronização sem fuso é descartada', () async {
    final c = await comConteudo(
      '{"synced_at":"2026-11-28T10:00:00","data":[]}',
    );

    expect(await c.read(), isNull);
  });

  test('item com tipo errado é descartado', () async {
    final c = await comConteudo(
      '{"synced_at":"2026-11-28T10:00:00Z","data":[{"id":1}]}',
    );

    expect(await c.read(), isNull);
  });
}
