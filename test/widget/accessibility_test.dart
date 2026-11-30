import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

final _transacoes = [
  for (var i = 0; i < 12; i++)
    Transaction(
      id: 'tx_$i',
      description: i.isEven ? 'Assinatura streaming premium anual' : 'Salário',
      amount: Money(123456789 + i),
      type: i.isEven ? TransactionType.expense : TransactionType.income,
      status: i % 3 == 0
          ? TransactionStatus.pending
          : TransactionStatus.completed,
      occurredAt: agora.subtract(Duration(hours: i * 7)),
      metadata: const {'channel': 'cartao'},
    ),
];

Future<void> pumpScaled(
  WidgetTester tester, {
  double scale = 2,
  Brightness brightness = Brightness.light,
}) async {
  tester.view
    ..physicalSize = const Size(360, 780)
    ..devicePixelRatio = 1
    ..platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.view.platformDispatcher.clearPlatformBrightnessTestValue);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 780),
        textScaler: TextScaler.linear(scale),
        platformBrightness: brightness,
      ),
      child: FinanceApp(
        dependencies: testDependencies(
          transactions: FakeTransactionRepository([snapshotDe(_transacoes)]),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initFormatting);

  testWidgets('fonte 2× sem overflow no dashboard, extrato e detalhes', (
    tester,
  ) async {
    await pumpScaled(tester);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Ver extrato'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ver extrato'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(find.text('Detalhes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tema escuro aplica o esquema escuro', (tester) async {
    await pumpScaled(tester, scale: 1, brightness: Brightness.dark);

    final context = tester.element(find.text('Saldo disponível'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tile anuncia tipo, valor e status para o leitor de tela', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpScaled(tester, scale: 1);
    await tester.scrollUntilVisible(
      find.text('Ver extrato'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(
        RegExp(
          r'^Saída, Assinatura streaming premium anual, − R\$ 1\.234\.567,89, Pendente',
        ),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('contraste dos textos atende as diretrizes', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpScaled(tester, scale: 1);

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
