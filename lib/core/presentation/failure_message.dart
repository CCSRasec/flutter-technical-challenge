import '../result/result.dart';

/// Texto para o usuário. Fica na apresentação: o domínio só diz o que houve.
String failureMessage(Failure failure) => switch (failure) {
  NoConnectionFailure() => 'Sem conexão com a internet.',
  RateLimitFailure(:final retryAfter?) =>
    'Muitas requisições. Tente de novo em ${retryAfter.inSeconds} s.',
  RateLimitFailure() => 'Muitas requisições. Tente de novo em instantes.',
  ServerFailure() => 'O servidor não respondeu como esperado.',
  InvalidDataFailure() => 'Recebemos dados inválidos do servidor.',
  NotConfiguredFailure() => 'Recurso não configurado neste ambiente.',
  UnexpectedFailure() => 'Algo deu errado.',
};
