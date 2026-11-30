import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../core/observability/crash_reporter.dart';
import 'app_config.dart';

/// Liga o Crashlytics quando o env traz o Firebase desta plataforma. Qualquer
/// falha aqui deixa o app subir sem relatório de crash, nunca sem app.
Future<CrashReporter> startCrashReporting(AppConfig config) async {
  final options = config.firebaseOptions(defaultTargetPlatform);
  if (options == null) return const NoopCrashReporter();
  try {
    await Firebase.initializeApp(options: options);
    final crashlytics = FirebaseCrashlytics.instance;
    // Em debug o erro já aparece no console; não polui o painel.
    await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
    await crashlytics.setCustomKey('flavor', config.flavor.name);
    return CrashlyticsReporter(crashlytics);
  } on Exception {
    return const NoopCrashReporter();
  }
}
