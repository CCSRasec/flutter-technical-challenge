import 'package:material_ui/material_ui.dart';

import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/transactions/presentation/details/transaction_details_page.dart';
import '../features/transactions/presentation/statement/statement_page.dart';

abstract final class AppRoutes {
  static const dashboard = '/';
  static const statement = '/extrato';
  static const transactionDetails = '/transacao';

  static Route<void> onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      dashboard => const DashboardPage(),
      statement => const StatementPage(),
      // Argumento validado: rota aberta com algo que não é id cai no "não
      // encontrada" em vez de quebrar.
      transactionDetails => TransactionDetailsPage(
        transactionId: switch (settings.arguments) {
          final String id => id,
          _ => '',
        },
      ),
      _ => const DashboardPage(),
    };
    return MaterialPageRoute<void>(settings: settings, builder: (_) => page);
  }
}
