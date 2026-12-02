import 'dart:io';

import 'package:extrato_financeiro/core/network/connectivity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('online quando o host aceita a conexão', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((s) => s.destroy());

    final connectivity = SocketConnectivity(
      host: InternetAddress.loopbackIPv4.address,
      port: server.port,
    );

    expect(await connectivity.isOnline(), isTrue);
  });

  test('offline quando a conexão é recusada', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close();

    final connectivity = SocketConnectivity(
      host: InternetAddress.loopbackIPv4.address,
      port: port,
    );

    expect(await connectivity.isOnline(), isFalse);
  });

  test('offline quando o host não resolve', () async {
    const connectivity = SocketConnectivity(host: 'host-inexistente.invalid');

    expect(await connectivity.isOnline(), isFalse);
  });
}
