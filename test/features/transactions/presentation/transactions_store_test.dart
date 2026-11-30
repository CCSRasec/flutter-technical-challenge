import 'dart:async';

import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction_snapshot.dart';
import 'package:extrato_financeiro/features/transactions/presentation/transactions_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fixtures/transaction_fixture.dart';
import '../../../helpers/fakes.dart';

void main() {
  test('começa carregando e passa a carregado', () async {
    final store = TransactionsStore(
      FakeTransactionRepository([
        snapshotDe([tx(cents: 100, id: 'a')]),
      ]),
    );
    final estados = <TransactionsState>[];
    store.addListener(() => estados.add(store.state));

    expect(store.state, isA<TransactionsLoading>());
    await store.load();

    expect(estados.last, isA<TransactionsLoaded>());
    expect(store.findById('a'), isNotNull);
    expect(store.findById('x'), isNull);
  });

  test('primeira carga aceita cache; refresh força o servidor', () async {
    final repo = FakeTransactionRepository([snapshotDe([])]);
    final store = TransactionsStore(repo);

    await store.load();
    await store.refresh();

    expect(repo.forceRefreshCalls, [false, true]);
  });

  test('sem dados e com falha: estado de erro', () async {
    final store = TransactionsStore(
      FakeTransactionRepository([const NoConnectionFailure()]),
    );

    await store.load();

    expect(
      store.state,
      isA<TransactionsFailed>().having(
        (s) => s.failure,
        'failure',
        isA<NoConnectionFailure>(),
      ),
    );
  });

  test(
    'refresh mostra os dados atuais marcando que está atualizando',
    () async {
      final resposta = Completer<Result<TransactionSnapshot>>();
      final store = TransactionsStore(
        FakeTransactionRepository([
          snapshotDe([tx(cents: 1)]),
          resposta,
        ]),
      );
      await store.load();

      final refresh = store.refresh();

      expect(
        store.state,
        isA<TransactionsLoaded>().having(
          (s) => s.isRefreshing,
          'refreshing',
          true,
        ),
      );
      resposta.complete(Ok(snapshotDe([tx(cents: 1)])));
      await refresh;
      expect(
        store.state,
        isA<TransactionsLoaded>().having((s) => s.isRefreshing, 'r', false),
      );
    },
  );

  test('refresh que falha mantém os dados e marca desatualizado', () async {
    final store = TransactionsStore(
      FakeTransactionRepository([
        snapshotDe([tx(cents: 1, id: 'a')]),
        const ServerFailure(503),
      ]),
    );
    await store.load();

    await store.refresh();

    final state = store.state as TransactionsLoaded;
    expect(state.snapshot.isStale, isTrue);
    expect(state.snapshot.transactions.single.id, 'a');
  });

  test('pedidos repetidos durante uma carga viram um só', () async {
    final resposta = Completer<Result<TransactionSnapshot>>();
    final repo = FakeTransactionRepository([resposta]);
    final store = TransactionsStore(repo);

    final a = store.load();
    final b = store.refresh();
    resposta.complete(Ok(snapshotDe([])));
    await Future.wait([a, b]);

    expect(repo.forceRefreshCalls, [false]);
  });

  test('duas cargas iniciais simultâneas viram uma só', () async {
    final resposta = Completer<Result<TransactionSnapshot>>();
    final repo = FakeTransactionRepository([resposta]);
    final store = TransactionsStore(repo);

    final a = store.load();
    final b = store.load();
    resposta.complete(Ok(snapshotDe([])));
    await Future.wait([a, b]);

    expect(repo.forceRefreshCalls, hasLength(1));
  });

  test('resposta que chega depois do dispose é ignorada', () async {
    final resposta = Completer<Result<TransactionSnapshot>>();
    final store = TransactionsStore(FakeTransactionRepository([resposta]));

    final carga = store.load();
    store.dispose();
    resposta.complete(Ok(snapshotDe([])));

    await expectLater(carga, completes);
  });
}
