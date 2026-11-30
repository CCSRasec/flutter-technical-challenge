import 'package:extrato_financeiro/core/network/network_exception.dart';
import 'package:extrato_financeiro/features/crypto/data/datasources/coingecko_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late List<http.Request> pedidos;

  HttpCoinGeckoDataSource fonte(
    http.Response Function(http.Request) responder,
  ) => HttpCoinGeckoDataSource(
    client: MockClient((request) async {
      pedidos.add(request);
      return responder(request);
    }),
    apiKey: 'chave-de-teste',
  );

  setUp(() => pedidos = []);

  test('simple/price em BRL, via HTTPS, com a chave no header', () async {
    final dto = await fonte(
      (_) => http.Response('{"bitcoin":{"brl":1.5}}', 200),
    ).fetchPrices(['bitcoin']);

    final pedido = pedidos.single;
    expect(pedido.url.scheme, 'https');
    expect(pedido.url.path, '/api/v3/simple/price');
    expect(pedido.url.queryParameters, {
      'ids': 'bitcoin',
      'vs_currencies': 'brl',
    });
    expect(pedido.headers['x-cg-demo-api-key'], 'chave-de-teste');
    expect(dto.brlByCoin, {'bitcoin': 1.5});
  });

  test('market_chart com vs_currency=brl e dias', () async {
    await fonte((_) => http.Response('{"prices":[]}', 200))
        .fetchMarketChart('bitcoin', days: 7);

    expect(pedidos.single.url.path, '/api/v3/coins/bitcoin/market_chart');
    expect(pedidos.single.url.queryParameters, {
      'vs_currency': 'brl',
      'days': '7',
    });
  });

  test('429 vira RateLimitException com o Retry-After em segundos', () async {
    final chamada = fonte(
      (_) => http.Response('', 429, headers: {'retry-after': '30'}),
    ).fetchPrices(['bitcoin']);

    await expectLater(
      chamada,
      throwsA(
        isA<RateLimitException>().having(
          (e) => e.retryAfter,
          'retryAfter',
          const Duration(seconds: 30),
        ),
      ),
    );
  });

  test('Retry-After em formato de data é ignorado', () async {
    final chamada = fonte(
      (_) => http.Response(
        '',
        429,
        headers: {'retry-after': 'Wed, 21 Oct 2026 07:28:00 GMT'},
      ),
    ).fetchPrices(['bitcoin']);

    await expectLater(
      chamada,
      throwsA(isA<RateLimitException>().having((e) => e.retryAfter, 'r', null)),
    );
  });

  test('outros status viram HttpStatusException', () async {
    await expectLater(
      fonte((_) => http.Response('', 401)).fetchPrices(['bitcoin']),
      throwsA(isA<HttpStatusException>().having((e) => e.statusCode, 's', 401)),
    );
  });

  test('erro de transporte vira NoConnectionException', () async {
    await expectLater(
      fonte((_) => throw http.ClientException('offline'))
          .fetchPrices(['bitcoin']),
      throwsA(isA<NoConnectionException>()),
    );
  });

  test('corpo que não é objeto JSON é FormatException', () async {
    await expectLater(
      fonte((_) => http.Response('[1,2]', 200)).fetchPrices(['bitcoin']),
      throwsFormatException,
    );
  });

  test('recusa URL sem HTTPS', () {
    expect(
      () => HttpCoinGeckoDataSource(
        client: MockClient((_) async => http.Response('', 200)),
        apiKey: 'k',
        baseUri: Uri.http('api.coingecko.com', '/api/v3'),
      ),
      throwsArgumentError,
    );
  });
}
