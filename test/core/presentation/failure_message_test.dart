import 'package:extrato_financeiro/core/presentation/failure_message.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada falha tem uma mensagem própria, sem detalhe técnico', () {
    final mensagens = [
      const NoConnectionFailure(),
      const RateLimitFailure(),
      const ServerFailure(500),
      const InvalidDataFailure('campo x'),
      const NotConfiguredFailure(),
      UnexpectedFailure(Exception('stack')),
    ].map(failureMessage).toList();

    expect(mensagens.toSet(), hasLength(mensagens.length));
    expect(mensagens.any((m) => m.contains('campo x')), isFalse);
    expect(mensagens.any((m) => m.contains('stack')), isFalse);
  });

  test('429 com Retry-After informa a espera', () {
    expect(
      failureMessage(const RateLimitFailure(retryAfter: Duration(seconds: 30))),
      contains('30 s'),
    );
  });
}
