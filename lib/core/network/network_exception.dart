/// Erros de transporte lançados pelos datasources remotos.
///
/// Não saem da camada de dados: o repositório converte em `Failure`.
sealed class NetworkException implements Exception {
  const NetworkException();
}

final class NoConnectionException extends NetworkException {
  const NoConnectionException();
}

final class RateLimitException extends NetworkException {
  const RateLimitException({this.retryAfter});

  final Duration? retryAfter;
}

final class HttpStatusException extends NetworkException {
  const HttpStatusException(this.statusCode);

  final int statusCode;
}
