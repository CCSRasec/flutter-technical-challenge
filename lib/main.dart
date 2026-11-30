import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_config.dart';
import 'app/dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  final dependencies = await AppDependencies.production(
    AppConfig.fromEnvironment(),
  );
  runApp(FinanceApp(dependencies: dependencies));
}
