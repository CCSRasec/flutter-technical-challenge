import 'dart:math';

import 'package:extrato_financeiro/core/network/network_exception.dart';
import 'package:extrato_financeiro/features/transactions/data/datasources/simulated_transaction_backend.dart';
import 'package:extrato_financeiro/features/transactions/data/dtos/transaction_dto.dart';
import 'package:extrato_financeiro/features/transactions/data/mappers/transaction_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

final _referencia = DateTime.utc(2026, 11, 28, 12);

SimulatedTransactionBackend backend({
  int count = 25,
  int seed = 42,
  double failureRate = 0,
  Random? failureRandom,
}) => SimulatedTransactionBackend(
  referenceDate: _referencia,
  count: count,
  seed: seed,
  latency: Duration.zero,
  failureRate: failureRate,
  failureRandom: failureRandom,
);

Future<List<TransactionDto>> todasAsPaginas(
  SimulatedTransactionBackend api, {
  int limit = 10,
}) async {
  final itens = <TransactionDto>[];
  String? cursor;
  do {
    final page = await api.fetchPage(cursor: cursor, limit: limit);
    itens.addAll(page.items);
    cursor = page.nextCursor;
  } while (cursor != null);
  return itens;
}

void main() {
  test('pagina por cursor até a última página', () async {
    final api = backend();

    final p1 = await api.fetchPage(limit: 10);
    final p2 = await api.fetchPage(cursor: p1.nextCursor, limit: 10);
    final p3 = await api.fetchPage(cursor: p2.nextCursor, limit: 10);

    expect([p1.items.length, p2.items.length, p3.items.length], [10, 10, 5]);
    expect(p1.nextCursor, isNotNull);
    expect(p3.nextCursor, isNull);
  });

  test(
    'percorrer todas as páginas traz cada transação uma única vez',
    () async {
      final itens = await todasAsPaginas(backend());

      expect(itens, hasLength(25));
      expect(itens.map((i) => i.id).toSet(), hasLength(25));
    },
  );

  test('entrega da mais recente para a mais antiga', () async {
    final datas = (await todasAsPaginas(backend()))
        .map((i) => DateTime.parse(i.createdAt))
        .toList();

    for (var i = 1; i < datas.length; i++) {
      expect(datas[i].isAfter(datas[i - 1]), isFalse);
    }
  });

  test('todos os registros gerados passam pelo mapper', () async {
    final itens = await todasAsPaginas(backend(count: 180), limit: 50);

    expect(itens.map(TransactionMapper.toEntity), hasLength(180));
  });

  test(
    'mesma semente gera os mesmos dados; outra semente gera outros',
    () async {
      final a = await todasAsPaginas(backend(seed: 1));
      final b = await todasAsPaginas(backend(seed: 1));
      final c = await todasAsPaginas(backend(seed: 2));

      String assinatura(List<TransactionDto> itens) =>
          itens.map((i) => '${i.id}:${i.amount}:${i.createdAt}').join('|');

      expect(assinatura(a), assinatura(b));
      expect(assinatura(a), isNot(assinatura(c)));
    },
  );

  test('cursor no fim exato da lista devolve página vazia e final', () async {
    final page = await backend().fetchPage(cursor: 'o25', limit: 10);

    expect(page.items, isEmpty);
    expect(page.nextCursor, isNull);
  });

  test('cursor inválido responde 400', () async {
    final api = backend();

    for (final cursor in ['xyz', 'o-1', 'o999', 'oabc']) {
      await expectLater(
        api.fetchPage(cursor: cursor, limit: 10),
        throwsA(
          isA<HttpStatusException>().having((e) => e.statusCode, 'status', 400),
        ),
      );
    }
  });

  test('com taxa de falha 1, toda chamada falha com erro de rede', () async {
    final api = backend(failureRate: 1, failureRandom: Random(7));

    for (var i = 0; i < 10; i++) {
      await expectLater(
        api.fetchPage(limit: 10),
        throwsA(isA<NetworkException>()),
      );
    }
  });

  test('sem conexão, responde como servidor inalcançável', () async {
    final api = SimulatedTransactionBackend(
      referenceDate: _referencia,
      latency: Duration.zero,
      isOnline: () async => false,
    );

    await expectLater(
      api.fetchPage(limit: 10),
      throwsA(isA<NoConnectionException>()),
    );
  });

  test('a conexão é conferida a cada página', () async {
    var online = true;
    final api = SimulatedTransactionBackend(
      referenceDate: _referencia,
      latency: Duration.zero,
      isOnline: () async => online,
    );

    final primeira = await api.fetchPage(limit: 10);
    online = false;

    await expectLater(
      api.fetchPage(cursor: primeira.nextCursor, limit: 10),
      throwsA(isA<NoConnectionException>()),
    );
  });

  test('com taxa de falha 0, nenhuma chamada falha', () async {
    final api = backend(failureRandom: Random(7));

    for (var i = 0; i < 10; i++) {
      expect((await api.fetchPage(limit: 10)).items, hasLength(10));
    }
  });
}
