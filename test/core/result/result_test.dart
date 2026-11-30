import 'package:extrato_financeiro/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

String describe(Result<int> result) => switch (result) {
  Ok(:final value) => 'ok:$value',
  Err(failure: RateLimitFailure(:final retryAfter)) =>
    'limite:${retryAfter?.inSeconds}',
  Err(failure: ServerFailure(:final statusCode)) => 'servidor:$statusCode',
  Err() => 'outra falha',
};

void main() {
  test('Ok carrega o valor', () {
    expect(describe(const Ok(42)), 'ok:42');
  });

  test('Err carrega a falha com seus dados', () {
    expect(
      describe(const Err(RateLimitFailure(retryAfter: Duration(seconds: 30)))),
      'limite:30',
    );
    expect(describe(const Err(ServerFailure(503))), 'servidor:503');
    expect(describe(const Err(NoConnectionFailure())), 'outra falha');
  });

  test('RateLimitFailure sem Retry-After deixa a espera indefinida', () {
    expect(const RateLimitFailure().retryAfter, isNull);
  });
}
