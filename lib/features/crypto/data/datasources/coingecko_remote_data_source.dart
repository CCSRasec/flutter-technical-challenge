import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/network/network_exception.dart';
import '../dtos/coingecko_dtos.dart';

/// Lança [NetworkException] em falha de transporte e [FormatException] em
/// resposta malformada.
abstract interface class CoinGeckoRemoteDataSource {
  Future<SimplePriceDto> fetchPrices(List<String> coinIds);

  Future<MarketChartDto> fetchMarketChart(String coinId, {required int days});
}

final class HttpCoinGeckoDataSource implements CoinGeckoRemoteDataSource {
  HttpCoinGeckoDataSource({
    required this._client,
    required this._apiKey,
    Uri? baseUri,
    this.timeout = const Duration(seconds: 10),
  }) : _baseUri = baseUri ?? Uri.https('api.coingecko.com', '/api/v3') {
    if (_baseUri.scheme != 'https') {
      throw ArgumentError('A CoinGecko só é acessada por HTTPS');
    }
  }

  final http.Client _client;
  final String _apiKey;
  final Uri _baseUri;
  final Duration timeout;

  @override
  Future<SimplePriceDto> fetchPrices(List<String> coinIds) async {
    final json = await _get('/simple/price', {
      'ids': coinIds.join(','),
      'vs_currencies': 'brl',
    });
    return SimplePriceDto.fromJson(json, coinIds);
  }

  @override
  Future<MarketChartDto> fetchMarketChart(
    String coinId, {
    required int days,
  }) async {
    final json = await _get(
      '/coins/${Uri.encodeComponent(coinId)}/market_chart',
      {'vs_currency': 'brl', 'days': '$days'},
    );
    return MarketChartDto.fromJson(json);
  }

  Future<Map<String, Object?>> _get(
    String path,
    Map<String, String> query,
  ) async {
    final uri = _baseUri.replace(
      path: '${_baseUri.path}$path',
      queryParameters: query,
    );

    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: {
              'accept': 'application/json',
              'x-cg-demo-api-key': _apiKey,
            },
          )
          .timeout(timeout);
    } on http.ClientException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    }

    switch (response.statusCode) {
      case 200:
        final body = jsonDecode(response.body);
        if (body is Map<String, Object?>) return body;
        throw const FormatException('Resposta da CoinGecko não é um objeto');
      case 429:
        throw RateLimitException(
          retryAfter: _parseRetryAfter(response.headers['retry-after']),
        );
      case final status:
        throw HttpStatusException(status);
    }
  }

  /// Só o formato em segundos; a forma de data HTTP é ignorada e o backoff
  /// exponencial assume.
  static Duration? _parseRetryAfter(String? header) {
    final seconds = int.tryParse(header?.trim() ?? '');
    if (seconds == null || seconds < 0) return null;
    return Duration(seconds: seconds);
  }
}
