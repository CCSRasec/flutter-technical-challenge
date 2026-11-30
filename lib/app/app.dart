import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatting/app_formatters.dart';
import '../core/time/local_calendar.dart';
import '../features/dashboard/presentation/dashboard_view_model.dart';
import '../features/transactions/presentation/statement/statement_view_model.dart';
import '../features/transactions/presentation/transactions_store.dart';
import 'dependencies.dart';
import 'routes.dart';
import 'theme.dart';

class FinanceApp extends StatelessWidget {
  const FinanceApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final deps = dependencies;
    return MultiProvider(
      providers: [
        Provider<LocalCalendar>.value(value: deps.calendar),
        Provider<AppFormatters>.value(value: deps.formatters),
        Provider<DateTime Function()>.value(value: deps.now),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => TransactionsStore(deps.transactionRepository)..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => DashboardViewModel(
            store: context.read<TransactionsStore>(),
            crypto: deps.cryptoRepository,
            preferences: deps.preferences,
            calendar: deps.calendar,
            deviceSecurity: deps.deviceSecurity,
            authenticator: deps.authenticator,
            now: deps.now,
          )..init(),
        ),
        ChangeNotifierProvider(
          create: (context) => StatementViewModel(
            store: context.read<TransactionsStore>(),
            calendar: deps.calendar,
            now: deps.now,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Extrato',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: AppRoutes.dashboard,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
