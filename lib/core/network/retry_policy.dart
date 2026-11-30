import 'dart:async';
import 'dart:math';

import 'network_exception.dart';

typedef Sleep = Future<void> Function(Duration duration);

/// Repete chamadas idempotentes quando o servidor pede para esperar (429) ou
/// está instável (5xx), com backoff exponencial e jitter.
///
/// Sem conexão não repete: o repositório cai para o cache na hora.
final class RetryPolicy {
  RetryPolicy({
    this.maxAttempts = 4,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 8),
    Sleep? sleep,
    Random? random,
  }) : assert(maxAttempts >= 1),
       _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random();

  final int maxAttempts;
  final Duration baseDelay;

  /// Teto de espera. Um Retry-After maior que isso não é esperado: a falha
  /// sobe para a tela, que avisa o usuário em vez de travar.
  final Duration maxDelay;

  final Sleep _sleep;
  final Random _random;

  Future<T> run<T>(Future<T> Function() call) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await call();
      } on NetworkException catch (e) {
        final delay = _delayFor(e, attempt);
        if (delay == null || attempt >= maxAttempts) rethrow;
        await _sleep(delay);
      }
    }
  }

  Duration? _delayFor(NetworkException error, int attempt) {
    switch (error) {
      case RateLimitException(:final retryAfter?):
        return retryAfter <= maxDelay ? retryAfter : null;
      case RateLimitException():
        return backoff(attempt);
      case HttpStatusException(:final statusCode) when statusCode >= 500:
        return backoff(attempt);
      case HttpStatusException():
      case NoConnectionException():
        return null;
    }
  }

  /// Metade fixa + metade sorteada ("equal jitter"): mantém o crescimento
  /// exponencial e espalha os clientes que falharam juntos.
  Duration backoff(int attempt) {
    final exponential = baseDelay * pow(2, attempt - 1).toInt();
    final capped = exponential > maxDelay ? maxDelay : exponential;
    final half = capped.inMicroseconds ~/ 2;
    return Duration(microseconds: half + _random.nextInt(half + 1));
  }
}
