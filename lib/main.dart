import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_config.dart';
import 'app/crash_reporting.dart';
import 'app/dependencies.dart';
import 'core/observability/crash_reporter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  installCrashHandlers(await startCrashReporting(config));
  await initializeDateFormatting('pt_BR');
  final dependencies = await AppDependencies.production(config);
  runApp(FinanceApp(dependencies: dependencies));
}
