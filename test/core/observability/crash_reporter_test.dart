import 'package:extrato_financeiro/core/observability/crash_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Recorder implements CrashReporter {
  final calls = <(Object, bool)>[];

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
  }) async => calls.add((error, fatal));
}

void main() {
  late FlutterExceptionHandler? original;

  setUp(() => original = FlutterError.onError);
  tearDown(() => FlutterError.onError = original);

  test('erro do framework vai como fatal', () {
    final presentOriginal = FlutterError.presentError;
    addTearDown(() => FlutterError.presentError = presentOriginal);
    FlutterError.presentError = (_) {};
    final recorder = _Recorder();
    installCrashHandlers(recorder);
    final erro = StateError('quebrou no build');

    FlutterError.onError!(FlutterErrorDetails(exception: erro, silent: true));

    expect(recorder.calls, [(erro, true)]);
  });

  test('erro assíncrono não tratado vai como fatal e é dado por tratado', () {
    final recorder = _Recorder();
    final erro = Exception('futuro sem catch');

    expect(reportUncaught(recorder, erro, StackTrace.empty), isTrue);
    expect(recorder.calls, [(erro, true)]);
  });

  test('sem Firebase o reporter não faz nada nem lança', () async {
    await const NoopCrashReporter().recordError(
      Exception('x'),
      StackTrace.empty,
      fatal: true,
    );
  });
}
