import 'dart:async';

import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/platform/local_authenticator.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/features/crypto/domain/entities/crypto_wallet.dart';
import 'package:extrato_financeiro/features/dashboard/presentation/dashboard_view_model.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:extrato_financeiro/features/transactions/presentation/transactions_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/transaction_fixture.dart';
import '../../helpers/fakes.dart';

CryptoWallet carteira(int totalCents) => CryptoWallet(
  pricedAt: agora,
  positions: [
    WalletPosition(
      holding: const CryptoHolding(
        coinId: 'bitcoin',
        symbol: 'BTC',
        name: 'Bitcoin',
        units: 1,
      ),
      unitPrice: const Money(1),
      value: Money(totalCents),
    ),
  ],
);

void main() {
  Future<DashboardViewModel> criar({
    Object? transacoes,
    FakeCryptoRepository? crypto,
    MemoryPreferences? prefs,
    bool? deviceLock = true,
    FakeAuthenticator? auth,
  }) async {
    final store = TransactionsStore(
      FakeTransactionRepository([transacoes ?? snapshotDe([])]),
    );
    await store.load();
    final vm = DashboardViewModel(
      store: store,
      crypto: crypto ?? FakeCryptoRepository(),
      preferences: prefs ?? MemoryPreferences(),
      calendar: saoPaulo,
      deviceSecurity: FakeDeviceSecurity(deviceLock),
      authenticator: auth,
      now: () => agora,
      recentCount: 2,
    );
    addTearDown(vm.dispose);
    return vm;
  }

  test('saldo conta só concluídas; resumo respeita o período', () async {
    final vm = await criar(
      transacoes: snapshotDe([
        tx(cents: 10000, at: agora.subtract(const Duration(days: 2))),
        tx(
          cents: 3000,
          type: TransactionType.expense,
          at: agora.subtract(const Duration(days: 1)),
        ),
        tx(
          cents: 999,
          status: TransactionStatus.pending,
          at: agora.subtract(const Duration(days: 1)),
        ),
        tx(cents: 50000, at: agora.subtract(const Duration(days: 40))),
      ]),
    );

    final content = vm.content as DashboardLoaded;
    expect(content.balance, const Money(57000));
    expect(content.summary.income, const Money(10000));
    expect(content.summary.expense, const Money(3000));
  });

  test('série do gráfico soma o mesmo que o resumo', () async {
    final vm = await criar(
      transacoes: snapshotDe([
        for (var d = 0; d < 100; d += 3)
          tx(
            cents: 100 + d,
            at: agora.subtract(Duration(days: d)),
          ),
      ]),
    );

    for (final period in DashboardPeriod.values) {
      vm.selectPeriod(period);
      final content = vm.content as DashboardLoaded;
      expect(
        Money.sum(content.series.map((b) => b.summary.income)),
        content.summary.income,
        reason: period.label,
      );
    }
  });

  test('trocar o período muda o número de barras', () async {
    final vm = await criar();

    vm.selectPeriod(DashboardPeriod.week);
    expect((vm.content as DashboardLoaded).series, hasLength(7));

    vm.selectPeriod(DashboardPeriod.quarter);
    expect((vm.content as DashboardLoaded).series, hasLength(13));
  });

  test('mostra as transações mais recentes até o limite', () async {
    final vm = await criar(
      transacoes: snapshotDe([
        tx(cents: 1, id: 'a'),
        tx(cents: 1, id: 'b'),
        tx(cents: 1, id: 'c'),
      ]),
    );

    expect((vm.content as DashboardLoaded).recent.map((t) => t.id), ['a', 'b']);
  });

  test('preferência de ocultar saldo é lida e gravada', () async {
    final prefs = MemoryPreferences(balanceHidden: true);
    final vm = await criar(prefs: prefs);

    await vm.init();
    expect(vm.balanceHidden, isTrue);

    await vm.toggleBalanceVisibility();
    expect(vm.balanceHidden, isFalse);
    expect(prefs.balanceHidden, isFalse);
  });

  group('revelar saldo exige autenticação', () {
    test('autenticado: revela e grava a preferência', () async {
      final prefs = MemoryPreferences(balanceHidden: true);
      final auth = FakeAuthenticator();
      final vm = await criar(prefs: prefs, auth: auth);
      await vm.init();

      expect(await vm.toggleBalanceVisibility(), isTrue);
      expect(vm.balanceHidden, isFalse);
      expect(prefs.balanceHidden, isFalse);
      expect(auth.calls, 1);
    });

    test('negado: continua oculto e não grava nada', () async {
      final prefs = MemoryPreferences(balanceHidden: true);
      final vm = await criar(
        prefs: prefs,
        auth: FakeAuthenticator(AuthOutcome.denied),
      );
      await vm.init();

      expect(await vm.toggleBalanceVisibility(), isFalse);
      expect(vm.balanceHidden, isTrue);
      expect(prefs.balanceHidden, isTrue);
    });

    test('aparelho sem bloqueio: revela, não há como pedir', () async {
      final vm = await criar(
        prefs: MemoryPreferences(balanceHidden: true),
        auth: FakeAuthenticator(AuthOutcome.unavailable),
      );
      await vm.init();

      expect(await vm.toggleBalanceVisibility(), isTrue);
      expect(vm.balanceHidden, isFalse);
    });

    test('ocultar não pede autenticação', () async {
      final auth = FakeAuthenticator(AuthOutcome.denied);
      final vm = await criar(auth: auth);
      await vm.init();

      expect(await vm.toggleBalanceVisibility(), isTrue);
      expect(vm.balanceHidden, isTrue);
      expect(auth.calls, 0);
    });
  });

  test('carteira: sem chave fica indisponível sem afetar o saldo', () async {
    final vm = await criar(transacoes: snapshotDe([tx(cents: 500)]));

    await vm.loadCrypto();

    expect(
      vm.crypto,
      isA<CryptoUnavailable>().having(
        (s) => s.failure,
        'f',
        isA<NotConfiguredFailure>(),
      ),
    );
    expect((vm.content as DashboardLoaded).balance, const Money(500));
  });

  test('carteira carregada; falha do gráfico não derruba a carteira', () async {
    final vm = await criar(
      crypto: FakeCryptoRepository(
        wallet: [carteira(1000)],
        history: const ServerFailure(500),
      ),
    );

    await vm.loadCrypto();

    final state = vm.crypto as CryptoLoaded;
    expect(state.wallet.total, const Money(1000));
    expect(state.history, isEmpty);
  });

  test('falha ao atualizar mantém a cotação anterior sinalizada', () async {
    final vm = await criar(
      crypto: FakeCryptoRepository(
        wallet: [carteira(1000), const RateLimitFailure()],
        history: [PricePoint(at: agora, price: const Money(1))],
      ),
    );

    await vm.loadCrypto();
    await vm.loadCrypto(forceRefresh: true);

    final state = vm.crypto as CryptoLoaded;
    expect(state.wallet.total, const Money(1000));
    expect(state.refreshFailure, isA<RateLimitFailure>());
  });

  test('resposta obsoleta da carteira é descartada', () async {
    final lenta = Completer<Result<CryptoWallet>>();
    final vm = await criar(
      crypto: FakeCryptoRepository(wallet: [lenta, carteira(2000)]),
    );

    final primeira = vm.loadCrypto();
    await vm.loadCrypto(forceRefresh: true);
    lenta.complete(Ok(carteira(1)));
    await primeira;

    expect((vm.crypto as CryptoLoaded).wallet.total, const Money(2000));
  });

  test('refresh atualiza transações e força a cotação', () async {
    final crypto = FakeCryptoRepository();
    final vm = await criar(crypto: crypto);

    await vm.refresh();

    expect(crypto.forceRefreshCalls, [true]);
  });

  test('aparelho sem bloqueio de tela liga o aviso', () async {
    final vm = await criar(deviceLock: false);

    await vm.init();

    expect(vm.deviceLockMissing, isTrue);
  });

  test('com bloqueio, ou sem resposta da plataforma, não avisa', () async {
    final comBloqueio = await criar();
    final semResposta = await criar(deviceLock: null);

    await comBloqueio.init();
    await semResposta.init();

    expect(comBloqueio.deviceLockMissing, isFalse);
    expect(semResposta.deviceLockMissing, isFalse);
  });
}
