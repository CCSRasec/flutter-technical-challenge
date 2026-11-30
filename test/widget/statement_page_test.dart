import 'dart:async';

import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

Transaction _t(
  int i, {
  String? description,
  TransactionType type = TransactionType.expense,
  TransactionStatus status = TransactionStatus.completed,
}) => Transaction(
  id: 'tx_$i',
  description: description ?? 'Compra $i',
  amount: Money(100 * (i + 1)),
  type: type,
  status: status,
  occurredAt: agora.subtract(Duration(hours: i * 5)),
  metadata: const {'channel': 'pix'},
);

Future<void> abrirExtrato(WidgetTester tester, List<Object> respostas) async {
  await pumpApp(
    tester,
    testDependencies(transactions: FakeTransactionRepository(respostas)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Ver extrato'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initFormatting);

  testWidgets('agrupa por dia com cabeçalho', (tester) async {
    await abrirExtrato(tester, [
      snapshotDe([for (var i = 0; i < 8; i++) _t(i)]),
    ]);

    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Ontem'), findsOneWidget);
    expect(find.text('Compra 0'), findsOneWidget);
  });

  testWidgets('erro sem dados: mensagem e tentar novamente', (tester) async {
    final repo = FakeTransactionRepository([
      const ServerFailure(503),
      snapshotDe([_t(0)]),
    ]);
    await pumpApp(tester, testDependencies(transactions: repo));
    await tester.pumpAndSettle();
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/extrato'),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('O servidor não respondeu como esperado.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Compra 0'), findsOneWidget);
  });

  testWidgets('busca com debounce filtra a lista', (tester) async {
    await abrirExtrato(tester, [
      snapshotDe([
        _t(0, description: 'Mercado'),
        _t(1, description: 'Farmácia'),
      ]),
    ]);

    await tester.enterText(find.byType(TextField), 'farmacia');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Mercado'), findsOneWidget, reason: 'debounce pendente');

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Mercado'), findsNothing);
    expect(find.text('Farmácia'), findsOneWidget);
  });

  testWidgets('filtro sem resultado mostra vazio e permite limpar', (
    tester,
  ) async {
    await abrirExtrato(tester, [
      snapshotDe([_t(0)]),
    ]);

    await tester.tap(find.text('Entradas'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma transação encontrada'), findsOneWidget);

    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Compra 0'), findsOneWidget);
  });

  testWidgets('lista vazia sem filtros', (tester) async {
    await abrirExtrato(tester, [snapshotDe([])]);

    expect(find.text('Nenhuma transação ainda'), findsOneWidget);
  });

  testWidgets('scroll infinito carrega mais itens ao rolar', (tester) async {
    await abrirExtrato(tester, [
      snapshotDe([for (var i = 0; i < 60; i++) _t(i)]),
    ]);
    expect(find.text('Compra 59'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Compra 59'),
      500,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('Compra 59'), findsOneWidget);
  });

  testWidgets('detalhes por rota nomeada, cópia do id e volta com filtro', (
    tester,
  ) async {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiado =
              (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    await abrirExtrato(tester, [
      snapshotDe([
        _t(0, description: 'Salário', type: TransactionType.income),
        _t(1, description: 'Mercado'),
      ]),
    ]);
    await tester.tap(find.text('Entradas'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salário'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes'), findsOneWidget);
    expect(find.text('tx_0'), findsOneWidget);
    expect(find.text('Pix'), findsOneWidget);
    expect(find.text(r'+ R$ 1,00'), findsOneWidget);

    await tester.tap(find.byTooltip('Copiar identificador'));
    await tester.pumpAndSettle();
    expect(copiado, 'tx_0');
    expect(find.text('Identificador copiado'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Mercado'), findsNothing, reason: 'filtro preservado');
  });

  testWidgets('pendente mostra o status e o aviso de fora do saldo', (
    tester,
  ) async {
    await abrirExtrato(tester, [
      snapshotDe([_t(0, status: TransactionStatus.pending)]),
    ]);

    expect(find.textContaining('Pendente'), findsWidgets);
    await tester.tap(find.text('Compra 0'));
    await tester.pumpAndSettle();
    expect(find.textContaining('não entra no saldo'), findsOneWidget);
  });
}
