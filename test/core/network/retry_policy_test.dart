import 'dart:math';

import 'package:extrato_financeiro/core/network/network_exception.dart';
import 'package:extrato_financeiro/core/network/retry_policy.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sorteio fixo: sempre devolve o máximo pedido, ou zero.
final class _FixedRandom implements Random {
  _FixedRandom({required this.max});

  final bool max;

  @override
  int nextInt(int limit) => max ? limit - 1 : 0;

  @override
  bool nextBool() => max;

  @override
  double nextDouble() => max ? 0.999 : 0;
}

void main() {
  late List<Duration> esperas;

  RetryPolicy politica({int maxAttempts = 4, bool sorteioMaximo = false}) =>
      RetryPolicy(
        maxAttempts: maxAttempts,
        baseDelay: const Duration(seconds: 1),
        maxDelay: const Duration(seconds: 8),
        sleep: (d) async => esperas.add(d),
        random: _FixedRandom(max: sorteioMaximo),
      );

  /// Falha com [erros] em ordem e depois devolve 'ok'.
  Future<String> Function() chamada(
    List<Exception> erros,
    List<int> contador,
  ) => () async {
    contador.add(1);
    if (erros.isNotEmpty) throw erros.removeAt(0);
    return 'ok';
  };

  setUp(() => esperas = []);

  test('429 sem Retry-After: espera cresce exponencialmente', () async {
    final tentativas = <int>[];

    final resultado = await politica(sorteioMaximo: true).run(
      chamada([
        const RateLimitException(),
        const RateLimitException(),
        const RateLimitException(),
      ], tentativas),
    );

    expect(resultado, 'ok');
    expect(tentativas, hasLength(4));
    // Metade fixa + metade sorteada no máximo: 1s, 2s, 4s.
    expect(esperas, [
      const Duration(seconds: 1),
      const Duration(seconds: 2),
      const Duration(seconds: 4),
    ]);
  });

  test('jitter nunca espera menos que a metade do backoff', () async {
    await politica().run(
      chamada([const RateLimitException(), const RateLimitException()], []),
    );

    expect(esperas, [
      const Duration(milliseconds: 500),
      const Duration(seconds: 1),
    ]);
  });

  test('respeita o Retry-After do servidor', () async {
    await politica().run(
      chamada([const RateLimitException(retryAfter: Duration(seconds: 3))], []),
    );

    expect(esperas, [const Duration(seconds: 3)]);
  });

  test('Retry-After acima do teto não espera: devolve a falha', () async {
    final tentativas = <int>[];

    await expectLater(
      politica().run(
        chamada([
          const RateLimitException(retryAfter: Duration(seconds: 60)),
        ], tentativas),
      ),
      throwsA(isA<RateLimitException>()),
    );
    expect(tentativas, hasLength(1));
    expect(esperas, isEmpty);
  });

  test('backoff respeita o teto', () {
    final p = politica(sorteioMaximo: true);

    expect(p.backoff(10), const Duration(seconds: 8));
  });

  test('desiste depois do número máximo de tentativas', () async {
    final tentativas = <int>[];

    await expectLater(
      politica(maxAttempts: 3).run(
        chamada([
          const HttpStatusException(503),
          const HttpStatusException(503),
          const HttpStatusException(503),
        ], tentativas),
      ),
      throwsA(isA<HttpStatusException>()),
    );
    expect(tentativas, hasLength(3));
    expect(esperas, hasLength(2));
  });

  test('5xx é repetido', () async {
    expect(
      await politica().run(chamada([const HttpStatusException(500)], [])),
      'ok',
    );
  });

  test('4xx (exceto 429) não é repetido', () async {
    final tentativas = <int>[];

    await expectLater(
      politica().run(chamada([const HttpStatusException(404)], tentativas)),
      throwsA(isA<HttpStatusException>()),
    );
    expect(tentativas, hasLength(1));
  });

  test('sem conexão não é repetido: o cache responde na hora', () async {
    final tentativas = <int>[];

    await expectLater(
      politica().run(chamada([const NoConnectionException()], tentativas)),
      throwsA(isA<NoConnectionException>()),
    );
    expect(tentativas, hasLength(1));
  });
}
