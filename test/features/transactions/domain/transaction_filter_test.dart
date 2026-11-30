import 'package:extrato_financeiro/core/time/date_range.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:extrato_financeiro/features/transactions/domain/services/transaction_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fixtures/transaction_fixture.dart';

Transaction _desc(String description) => Transaction(
  id: description,
  description: description,
  amount: tx(cents: 1).amount,
  type: TransactionType.expense,
  status: TransactionStatus.completed,
  occurredAt: DateTime.utc(2026, 11, 15),
);

void main() {
  test('filtro vazio deixa tudo passar', () {
    final todas = [
      tx(cents: 1, type: TransactionType.expense),
      tx(cents: 1, status: TransactionStatus.failed),
    ];

    expect(TransactionFilter.none.apply(todas), todas);
  });

  test('tipo', () {
    final entrada = tx(cents: 1);
    final saida = tx(cents: 1, type: TransactionType.expense);

    expect(
      TransactionFilter(type: TransactionType.expense).apply([entrada, saida]),
      [saida],
    );
  });

  test('vários status combinam com OU entre si', () {
    final pendente = tx(cents: 1, status: TransactionStatus.pending);
    final falha = tx(cents: 1, status: TransactionStatus.failed);
    final concluida = tx(cents: 1);

    expect(
      TransactionFilter(
        statuses: {TransactionStatus.pending, TransactionStatus.failed},
      ).apply([pendente, falha, concluida]),
      [pendente, falha],
    );
  });

  test('critérios diferentes combinam com E', () {
    final alvo = tx(
      cents: 1,
      type: TransactionType.expense,
      status: TransactionStatus.pending,
    );
    final soTipo = tx(cents: 1, type: TransactionType.expense);
    final soStatus = tx(cents: 1, status: TransactionStatus.pending);

    expect(
      TransactionFilter(
        type: TransactionType.expense,
        statuses: {TransactionStatus.pending},
      ).apply([alvo, soTipo, soStatus]),
      [alvo],
    );
  });

  test('período é meio-aberto: inclui o início, exclui o fim', () {
    final periodo = DateRange(
      start: DateTime.utc(2026, 11, 1),
      end: DateTime.utc(2026, 11, 2),
    );
    final noInicio = tx(cents: 1, at: DateTime.utc(2026, 11, 1));
    final noFim = tx(cents: 1, at: DateTime.utc(2026, 11, 2));

    expect(TransactionFilter(period: periodo).apply([noInicio, noFim]), [
      noInicio,
    ]);
  });

  test('busca ignora caixa, acento e espaços extras', () {
    final farmacia = _desc('Farmácia São João');
    final mercado = _desc('Mercado');

    expect(
      TransactionFilter(query: '  FARMACIA   sao ').apply([farmacia, mercado]),
      [farmacia],
    );
  });

  test('busca encontra trecho no meio da descrição', () {
    final pix = _desc('Pix recebido');

    expect(TransactionFilter(query: 'receb').apply([pix]), [pix]);
  });

  test('busca é limitada ao tamanho máximo', () {
    final filtro = TransactionFilter(query: 'a' * 80);

    expect(filtro.query, hasLength(TransactionFilter.maxQueryLength));
  });

  test('a lista de status do filtro é imutável', () {
    final filtro = TransactionFilter(statuses: {TransactionStatus.pending});

    expect(
      () => filtro.statuses.add(TransactionStatus.failed),
      throwsUnsupportedError,
    );
  });
}
