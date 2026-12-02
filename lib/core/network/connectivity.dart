import 'dart:async';
import 'dart:io';

/// Diz se o aparelho alcança a internet abrindo uma conexão TCP com [host].
///
/// Só consultar o DNS não basta: o sistema pode responder do cache mesmo em
/// modo avião.
final class SocketConnectivity {
  const SocketConnectivity({
    this.host = 'api.coingecko.com',
    this.port = 443,
    this.timeout = const Duration(seconds: 3),
  });

  final String host;
  final int port;
  final Duration timeout;

  Future<bool> isOnline() async {
    try {
      final socket = await Socket.connect(host, port, timeout: timeout);
      socket.destroy();
      return true;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }
}
