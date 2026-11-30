import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/app/dependencies.dart';
import 'package:extrato_financeiro/core/preferences/user_preferences.dart';
import 'package:extrato_financeiro/core/time/local_calendar.dart';
import 'package:extrato_financeiro/features/crypto/data/repositories/crypto_repository_impl.dart';
import 'package:extrato_financeiro/features/transactions/data/datasources/simulated_transaction_backend.dart';
import 'package:extrato_financeiro/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:extrato_financeiro/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

final class _MemoryCache implements TransactionLocalDataSource {
  CachedTransactions? stored;

  @override
  Future<CachedTransactions?> read() async => stored;

  @override
  Future<void> write(CachedTransactions cache) async => stored = cache;
}

final class _MemoryPreferences implements UserPreferences {
  bool hidden = false;

  @override
  Future<bool> loadBalanceHidden() async => hidden;

  @override
  Future<void> saveBalanceHidden({required bool hidden}) async =>
      this.hidden = hidden;
}

/// Fluxo principal com as peças reais da camada de dados (backend simulado,
/// repositório, mapper) e só o armazenamento em memória.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'dashboard → extrato → filtro → detalhes → voltar preserva o filtro',
    (tester) async {
      await initializeDateFormatting('pt_BR');
      final now = DateTime.utc(2026, 11, 28, 15);
      DateTime clock() => now;

      await tester.pumpWidget(
        FinanceApp(
          dependencies: AppDependencies(
            transactionRepository: TransactionRepositoryImpl(
              remote: SimulatedTransactionBackend(
                referenceDate: now,
                latency: const Duration(milliseconds: 50),
              ),
              local: _MemoryCache(),
              now: clock,
            ),
            cryptoRepository: const UnavailableCryptoRepository(),
            preferences: _MemoryPreferences(),
            calendar: const FixedOffsetCalendar(Duration(hours: -3)),
            now: clock,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Saldo disponível'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Ver extrato'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Ver extrato'));
      await tester.pumpAndSettle();
      expect(find.text('Extrato'), findsOneWidget);

      await tester.tap(find.text('Entradas'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.north_east), findsNothing);

      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();
      expect(find.text('Detalhes'), findsOneWidget);
      expect(find.text('Entrada'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.north_east), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver extrato'));
      await tester.pumpAndSettle();

      final entradas = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Entradas'),
      );
      expect(entradas.selected, isTrue);
    },
  );
}
