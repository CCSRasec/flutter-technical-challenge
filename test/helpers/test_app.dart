import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/app/dependencies.dart';
import 'package:extrato_financeiro/features/crypto/domain/repositories/crypto_repository.dart';
import 'package:extrato_financeiro/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

Future<void> initFormatting() => initializeDateFormatting('pt_BR');

AppDependencies testDependencies({
  required TransactionRepository transactions,
  CryptoRepository? crypto,
  MemoryPreferences? preferences,
  bool? deviceLockEnabled = true,
  FakeAuthenticator? authenticator,
}) => AppDependencies(
  transactionRepository: transactions,
  cryptoRepository: crypto ?? FakeCryptoRepository(),
  preferences: preferences ?? MemoryPreferences(),
  calendar: saoPaulo,
  now: () => agora,
  deviceSecurity: FakeDeviceSecurity(deviceLockEnabled),
  authenticator: authenticator,
);

/// Tela alta de celular: o dashboard inteiro cabe sem rolar.
Future<void> pumpApp(
  WidgetTester tester,
  AppDependencies deps, {
  Size size = const Size(420, 1800),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FinanceApp(dependencies: deps));
}
