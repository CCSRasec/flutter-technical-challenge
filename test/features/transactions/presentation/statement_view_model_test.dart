import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/core/time/calendar_day.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/period_choice.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction_snapshot.dart';
import 'package:extrato_financeiro/features/transactions/presentation/statement/statement_view_model.dart';
import 'package:extrato_financeiro/features/transactions/presentation/transactions_store.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fixtures/transaction_fixture.dart';
import '../../../helpers/fakes.dart';

Transaction _t(
  String id, {
  String description = 'Mercado',
  TransactionType type = TransactionType.expense,
  TransactionStatus status = TransactionStatus.completed,
  DateTime? at,
}) => Transaction(
  id: id,
  description: description,
  amount: tx(cents: 1000).amount,
  type: type,
  status: status,
  occurredAt: at ?? agora.subtract(const Duration(hours: 1)),
);

List<String> _ids(StatementViewModel vm) => [
  for (final g in (vm.state as StatementLoaded).groups)
    for (final t in g.transactions) t.id,
];

void main() {
  Future<(StatementViewModel, TransactionsStore)> criar(
    Object resposta, {
    int pageSize = 20,
  }) async {
    final store = TransactionsStore(FakeTransactionRepository([resposta]));
    await store.load();
    final vm = StatementViewModel(
      store: store,
      calendar: saoPaulo,
      now: () => agora,
      pageSize: pageSize,
    );
    addTearDown(vm.dispose);
    return (vm, store);
  }

  test('reflete carregando e erro do store', () async {
    final store = TransactionsStore(
      FakeTransactionRepository([const NoConnectionFailure()]),
    );
    final vm = StatementViewModel(store: store, calendar: saoPaulo);
    addTearDown(vm.dispose);

    expect(vm.state, isA<StatementLoading>());
    await store.load();
    expect(vm.state, isA<StatementFailed>());
  });

  test('filtra por tipo', () async {
    final (vm, _) = await criar(
      snapshotDe([_t('in', type: TransactionType.income), _t('out')]),
    );

    vm.setType(TransactionType.income);

    expect(_ids(vm), ['in']);
    expect(vm.filters.isActive, isTrue);
  });

  test('filtros combinados: tipo + status', () async {
    final (vm, _) = await criar(
      snapshotDe([
        _t('a', status: TransactionStatus.pending),
        _t(
          'b',
          type: TransactionType.income,
          status: TransactionStatus.pending,
        ),
        _t('c'),
      ]),
    );

    vm
      ..setType(TransactionType.expense)
      ..toggleStatus(TransactionStatus.pending);

    expect(_ids(vm), ['a']);

    vm.toggleStatus(TransactionStatus.pending);
    expect(_ids(vm), ['a', 'c']);
  });

  test('período usa o calendário local e o relógio injetado', () async {
    final (vm, _) = await criar(
      snapshotDe([
        // 28/11 01:00 UTC = 27/11 22:00 em São Paulo: é "ontem".
        _t('ontem-local', at: DateTime.utc(2026, 11, 28, 1)),
        _t('hoje', at: DateTime.utc(2026, 11, 28, 12)),
      ]),
    );

    vm.setPeriod(const LastDays(1));

    expect(_ids(vm), ['hoje']);
  });

  test('período personalizado', () async {
    final (vm, _) = await criar(
      snapshotDe([
        _t('dentro', at: DateTime.utc(2026, 11, 10, 12)),
        _t('fora', at: DateTime.utc(2026, 11, 20, 12)),
      ]),
    );

    vm.setPeriod(
      CustomDays(CalendarDay(2026, 11, 1), CalendarDay(2026, 11, 15)),
    );

    expect(_ids(vm), ['dentro']);
  });

  test('busca só aplica depois do debounce, com o último texto', () async {
    final (vm, _) = await criar(
      snapshotDe([
        _t('m', description: 'Mercado'),
        _t('f', description: 'Farmácia'),
      ]),
    );

    fakeAsync((async) {
      vm.onSearchChanged('mer');
      async.elapse(const Duration(milliseconds: 200));
      vm.onSearchChanged('farm');
      async.elapse(const Duration(milliseconds: 399));
      expect(_ids(vm), ['m', 'f'], reason: 'ainda dentro do debounce');

      async.elapse(const Duration(milliseconds: 1));
      expect(_ids(vm), ['f']);
      expect(vm.searchText, 'farm');
    });
  });

  test('scroll infinito revela a próxima página sem repetir itens', () async {
    final (vm, _) = await criar(
      snapshotDe([
        for (var i = 0; i < 45; i++)
          _t('t$i', at: agora.subtract(Duration(minutes: i))),
      ]),
    );

    expect((vm.state as StatementLoaded).visibleCount, 20);
    expect((vm.state as StatementLoaded).hasMore, isTrue);

    vm.loadMore();
    vm.loadMore();

    final state = vm.state as StatementLoaded;
    expect(state.visibleCount, 45);
    expect(state.hasMore, isFalse);
    expect(_ids(vm).toSet(), hasLength(45));
    expect(_ids(vm).first, 't0');
  });

  test('sem mais páginas, loadMore não faz nada', () async {
    final (vm, _) = await criar(snapshotDe([_t('a')]));
    var notificacoes = 0;
    vm.addListener(() => notificacoes++);

    vm.loadMore();

    expect(notificacoes, 0);
  });

  test('mudar filtro volta para a primeira página e para o topo', () async {
    final (vm, _) = await criar(
      snapshotDe([
        for (var i = 0; i < 45; i++)
          _t(
            't$i',
            type: i.isEven ? TransactionType.income : TransactionType.expense,
          ),
      ]),
    );
    vm
      ..loadMore()
      ..scrollOffset = 900;

    vm.setType(TransactionType.income);

    expect((vm.state as StatementLoaded).visibleCount, 20);
    expect(vm.scrollOffset, 0);
  });

  test('atualização do store preserva filtros e página', () async {
    final (vm, store) = await criar(
      snapshotDe([for (var i = 0; i < 45; i++) _t('t$i')]),
    );
    vm
      ..setType(TransactionType.expense)
      ..loadMore()
      ..scrollOffset = 500;

    await store.refresh();

    expect(vm.filters.type, TransactionType.expense);
    expect((vm.state as StatementLoaded).visibleCount, 40);
    expect(vm.scrollOffset, 500);
  });

  test('mesmo filtro de novo não notifica', () async {
    final (vm, _) = await criar(snapshotDe([_t('a')]));
    var notificacoes = 0;
    vm.addListener(() => notificacoes++);

    vm.setPeriod(const AllTime());

    expect(notificacoes, 0);
  });

  test('limpar filtros zera busca e critérios', () async {
    final (vm, _) = await criar(
      snapshotDe([
        _t('a', description: 'Mercado'),
        _t('b', description: 'Luz'),
      ]),
    );
    fakeAsync((async) {
      vm
        ..setType(TransactionType.income)
        ..onSearchChanged('luz');
      async.elapse(const Duration(milliseconds: 100));

      vm.clearFilters();
      async.elapse(const Duration(seconds: 1));

      expect(vm.filters.isActive, isFalse);
      expect(vm.searchText, '');
      expect(_ids(vm), ['a', 'b']);
    });
  });

  test('sem resultado: carregado e vazio', () async {
    final (vm, _) = await criar(snapshotDe([_t('a')]));

    vm.setType(TransactionType.income);

    expect((vm.state as StatementLoaded).isEmpty, isTrue);
  });

  test('desatualizado propaga isStale e syncedAt', () async {
    final sincronizado = agora.subtract(const Duration(hours: 2));
    final (vm, _) = await criar(
      TransactionSnapshot(
        transactions: [_t('a')],
        syncedAt: sincronizado,
        isStale: true,
      ),
    );

    final state = vm.state as StatementLoaded;
    expect(state.isStale, isTrue);
    expect(state.syncedAt, sincronizado);
  });
}
