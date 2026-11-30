import 'dart:async';

import 'package:extrato_financeiro/core/network/in_flight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mesma chave em andamento devolve o mesmo resultado', () async {
    final inFlight = InFlight<String, int>();
    final resposta = Completer<int>();
    var chamadas = 0;

    Future<int> buscar() {
      chamadas++;
      return resposta.future;
    }

    final a = inFlight.run('k', buscar);
    final b = inFlight.run('k', buscar);
    resposta.complete(7);

    expect(await a, 7);
    expect(await b, 7);
    expect(chamadas, 1);
  });

  test('chaves diferentes não se misturam', () async {
    final inFlight = InFlight<String, int>();

    final a = inFlight.run('a', () async => 1);
    final b = inFlight.run('b', () async => 2);

    expect([await a, await b], [1, 2]);
  });

  test('libera a chave quando termina, inclusive com erro', () async {
    final inFlight = InFlight<String, int>();

    await expectLater(
      inFlight.run('k', () async => throw Exception('falhou')),
      throwsException,
    );
    expect(inFlight.isRunning('k'), isFalse);

    expect(await inFlight.run('k', () async => 2), 2);
  });
}
