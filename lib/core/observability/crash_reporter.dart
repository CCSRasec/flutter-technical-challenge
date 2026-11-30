import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Só recebe erro e stack trace: nada de saldo, descrição ou identificador do
/// usuário vai para fora do aparelho.
abstract interface class CrashReporter {
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
  });
}

/// Sem Firebase configurado (testes, forks, CI sem secrets).
final class NoopCrashReporter implements CrashReporter {
  const NoopCrashReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
  }) async {}
}

final class CrashlyticsReporter implements CrashReporter {
  const CrashlyticsReporter(this._crashlytics);

  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
  }) => _crashlytics.recordError(error, stack, fatal: fatal);
}

/// Erros do framework e erros assíncronos que ninguém tratou viram fatais.
void installCrashHandlers(CrashReporter reporter) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    reporter.recordError(
      details.exception,
      details.stack ?? StackTrace.empty,
      fatal: true,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) =>
      reportUncaught(reporter, error, stack);
}

/// `true` diz ao engine que o erro já foi tratado.
bool reportUncaught(CrashReporter reporter, Object error, StackTrace stack) {
  reporter.recordError(error, stack, fatal: true);
  return true;
}
