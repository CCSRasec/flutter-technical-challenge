import 'dart:async';

import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/platform/local_authenticator.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/features/crypto/domain/entities/crypto_wallet.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/transaction_fixture.dart';
import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  setUpAll(initFormatting);

  testWidgets('carregando enquanto o repositório não responde', (tester) async {
    final resposta = Completer<Result<TransactionSnapshot>>();
    await pumpApp(
      tester,
      testDependencies(transactions: FakeTransactionRepository([resposta])),
    );

    expect(find.bySemanticsLabel('Carregando saldo'), findsOneWidget);

    resposta.complete(Ok(snapshotDe([])));
    await tester.pumpAndSettle();
    expect(find.text('Saldo disponível'), findsOneWidget);
  });

  testWidgets('erro sem cache mostra mensagem e tenta de novo', (tester) async {
    final repo = FakeTransactionRepository([
      const NoConnectionFailure(),
      snapshotDe([tx(cents: 12345)]),
    ]);
    await pumpApp(tester, testDependencies(transactions: repo));
    await tester.pumpAndSettle();

    expect(find.text('Você está offline'), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(r'Saldo disponível R$ 123,45'),
      findsOneWidget,
    );
    expect(repo.forceRefreshCalls, [false, true]);
  });

  testWidgets('sem transações: saldo zero e aviso de lista vazia', (
    tester,
  ) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([snapshotDe([])]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(r'R$ 0,00'), findsWidgets);
    expect(find.text('Nenhuma transação ainda.'), findsOneWidget);
  });

  testWidgets('dados do cache exibem o aviso de desatualizado', (tester) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([
          snapshotDe(
            [tx(cents: 100)],
            isStale: true,
            syncedAt: DateTime.utc(2026, 11, 28, 17, 32),
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    // 17:32 UTC = 14:32 em São Paulo.
    expect(
      find.text('Dados de 14:32, podem estar desatualizados.'),
      findsOneWidget,
    );
  });

  testWidgets('ocultar saldo troca o valor e persiste a escolha', (
    tester,
  ) async {
    final prefs = MemoryPreferences();
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([
          snapshotDe([tx(cents: 98765)]),
        ]),
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(r'Saldo disponível R$ 987,65'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Ocultar saldo'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel(r'Saldo disponível R$ 987,65'), findsNothing);
    expect(find.bySemanticsLabel('Saldo disponível oculto'), findsOneWidget);
    expect(prefs.balanceHidden, isTrue);
  });

  testWidgets('saldo começa oculto se a preferência salva diz isso', (
    tester,
  ) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([
          snapshotDe([tx(cents: 98765)]),
        ]),
        preferences: MemoryPreferences(balanceHidden: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Saldo disponível oculto'), findsOneWidget);
  });

  testWidgets('autenticação negada mantém o saldo oculto e avisa', (
    tester,
  ) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([
          snapshotDe([tx(cents: 98765)]),
        ]),
        preferences: MemoryPreferences(balanceHidden: true),
        authenticator: FakeAuthenticator(AuthOutcome.denied),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Mostrar saldo'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Saldo disponível oculto'), findsOneWidget);
    expect(find.text('Saldo mantido oculto.'), findsOneWidget);
  });

  testWidgets('carteira cripto sem chave avisa e o resto funciona', (
    tester,
  ) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([
          snapshotDe([tx(cents: 100)]),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('chave da CoinGecko não configurada'),
      findsOneWidget,
    );
    expect(find.text(r'R$ 1,00'), findsWidgets);
  });

  testWidgets('carteira cripto com cotação mostra total e posições', (
    tester,
  ) async {
    final wallet = CryptoWallet(
      pricedAt: DateTime.utc(2026, 11, 28, 18),
      positions: const [
        WalletPosition(
          holding: CryptoHolding(
            coinId: 'bitcoin',
            symbol: 'BTC',
            name: 'Bitcoin',
            units: 1,
          ),
          unitPrice: Money(1),
          value: Money(500000),
        ),
      ],
    );
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([snapshotDe([])]),
        crypto: FakeCryptoRepository(
          wallet: [wallet],
          history: [
            PricePoint(at: DateTime.utc(2026, 11, 21), price: const Money(1)),
            PricePoint(at: DateTime.utc(2026, 11, 28), price: const Money(2)),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bitcoin (BTC)'), findsOneWidget);
    expect(find.text('Cotação de 15:00 (CoinGecko)'), findsOneWidget);
    expect(find.text('Bitcoin nos últimos 7 dias'), findsOneWidget);
  });

  testWidgets('entrada e saída diferem por ícone e sinal, não só cor', (
    tester,
  ) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([
          snapshotDe([
            tx(cents: 1000, id: 'in'),
            tx(cents: 500, id: 'out', type: TransactionType.expense),
          ]),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(r'+ R$ 10,00'), findsWidgets);
    expect(find.text(r'− R$ 5,00'), findsWidgets);
    expect(find.byIcon(Icons.south_west), findsWidgets);
    expect(find.byIcon(Icons.north_east), findsWidgets);
  });

  testWidgets('trocar o período atualiza o resumo', (tester) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([
          snapshotDe([
            tx(cents: 1000, at: agora.subtract(const Duration(days: 1))),
            tx(cents: 7000, at: agora.subtract(const Duration(days: 20))),
          ]),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(r'+ R$ 80,00'), findsOneWidget);

    await tester.tap(find.text('7 dias'));
    await tester.pumpAndSettle();

    expect(find.text(r'+ R$ 80,00'), findsNothing);
    expect(find.text(r'R$ 10,00'), findsOneWidget);
  });

  testWidgets('aviso de aparelho sem bloqueio de tela', (tester) async {
    await pumpApp(
      tester,
      testDependencies(
        transactions: FakeTransactionRepository([snapshotDe([])]),
        deviceLockEnabled: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('sem bloqueio de tela'), findsOneWidget);
  });
}
