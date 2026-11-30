/// Falhas que podem chegar até a apresentação.
///
/// Não carregam texto para o usuário: a mensagem é decisão da tela.
sealed class Failure {
  const Failure();
}

final class NoConnectionFailure extends Failure {
  const NoConnectionFailure();
}

final class RateLimitFailure extends Failure {
  const RateLimitFailure({this.retryAfter});

  final Duration? retryAfter;
}

final class ServerFailure extends Failure {
  const ServerFailure(this.statusCode);

  final int statusCode;
}

final class InvalidDataFailure extends Failure {
  const InvalidDataFailure(this.detail);

  final String detail;
}

/// Recurso opcional sem configuração (ex.: chave de API ausente).
final class NotConfiguredFailure extends Failure {
  const NotConfiguredFailure();
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(this.error);

  final Object error;
}
