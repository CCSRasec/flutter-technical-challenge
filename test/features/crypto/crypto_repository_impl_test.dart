import 'dart:async';

import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/network/network_exception.dart';
import 'package:extrato_financeiro/core/network/retry_policy.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/features/crypto/data/datasources/coingecko_remote_data_source.dart';
import 'package:extrato_financeiro/features/crypto/data/dtos/coingecko_dtos.dart';
import 'package:extrato_financeiro/features/crypto/data/repositories/crypto_repository_impl.dart';
import 'package:extrato_financeiro/features/crypto/domain/entities/crypto_wallet.dart';
import 'package:flutter_test/flutter_test.dart';

final class FakeCoinGecko implements CoinGeckoRemoteDataSource {
  final priceResponses = <Object>[];
  final chartResponses = <Object>[];
  var priceCalls = 0;
  var chartCalls = 0;

  @override
  Future<SimplePriceDto> fetchPrices(List<String> coinIds) async {
    priceCalls++;
    return _next(priceResponses);
  }

  @override
  Future<MarketChartDto> fetchMarketChart(
    String coinId, {
    required int days,
  }) async {
    chartCalls++;
    return _next(chartResponses);
  }

  Future<T> _next<T>(List<Object> queue) async {
    final next = queue.removeAt(0);
    if (next is Completer<T>) return next.future;
    if (next is Exception) throw next;
    return next as T;
  }
}

const _btc = CryptoHolding(
  coinId: 'bitcoin',
  symbol: 'BTC',
  name: 'Bitcoin',
  units: 100000000,
);

void main() {
  late FakeCoinGecko remote;
  late DateTime agora;

  CryptoRepositoryImpl repo() => CryptoRepositoryImpl(
    remote: remote,
    holdings: const [_btc],
    now: () => agora,
    retry: RetryPolicy(sleep: (_) async {}),
  );

  setUp(() {
    remote = FakeCoinGecko();
    agora = DateTime.utc(2026, 11, 28, 15);
  });

  test('monta a carteira a partir da cotação', () async {
    remote.priceResponses.add(const SimplePriceDto({'bitcoin': 400000}));

    final result = await repo().loadWallet();

    expect(
      result,
      isA<Ok<CryptoWallet>>().having(
        (r) => r.value.total,
        'total',
        const Money(40000000),
      ),
    );
  });

  test('dentro do TTL não chama a API de novo', () async {
    remote.priceResponses.add(const SimplePriceDto({'bitcoin': 1}));
    final r = repo();

    await r.loadWallet();
    agora = agora.add(const Duration(seconds: 59));
    await r.loadWallet();

    expect(remote.priceCalls, 1);
  });

  test('depois do TTL, ou com forceRefresh, chama de novo', () async {
    remote.priceResponses.addAll(const [
      SimplePriceDto({'bitcoin': 1}),
      SimplePriceDto({'bitcoin': 2}),
      SimplePriceDto({'bitcoin': 3}),
    ]);
    final r = repo();

    await r.loadWallet();
    agora = agora.add(const Duration(minutes: 1));
    await r.loadWallet();
    await r.loadWallet(forceRefresh: true);

    expect(remote.priceCalls, 3);
  });

  test('chamadas simultâneas viram uma só', () async {
    final resposta = Completer<SimplePriceDto>();
    remote.priceResponses.add(resposta);
    final r = repo();

    final a = r.loadWallet();
    final b = r.loadWallet();
    resposta.complete(const SimplePriceDto({'bitcoin': 1}));
    await Future.wait([a, b]);

    expect(remote.priceCalls, 1);
  });

  test('429 é repetido com backoff', () async {
    remote.priceResponses.addAll(const [
      RateLimitException(),
      SimplePriceDto({'bitcoin': 1}),
    ]);

    expect(await repo().loadWallet(), isA<Ok<CryptoWallet>>());
    expect(remote.priceCalls, 2);
  });

  test('falha vira Failure, sem exceção crua', () async {
    remote.priceResponses.add(const HttpStatusException(401));

    expect(
      await repo().loadWallet(),
      isA<Err<CryptoWallet>>().having(
        (e) => e.failure,
        'failure',
        isA<ServerFailure>(),
      ),
    );
  });

  test('histórico também usa TTL por moeda e período', () async {
    remote.chartResponses.addAll(const [
      MarketChartDto([(1, 10)]),
      MarketChartDto([(1, 20)]),
    ]);
    final r = repo();

    await r.loadPriceHistory('bitcoin', days: 7);
    await r.loadPriceHistory('bitcoin', days: 7);
    final outroPeriodo = await r.loadPriceHistory('bitcoin', days: 30);

    expect(remote.chartCalls, 2);
    expect(
      outroPeriodo,
      isA<Ok<List<PricePoint>>>().having(
        (r) => r.value.single.price,
        'price',
        const Money(2000),
      ),
    );
  });

  test('sem chave: repositório indisponível devolve NotConfigured', () async {
    const r = UnavailableCryptoRepository();

    expect(
      await r.loadWallet(),
      isA<Err<CryptoWallet>>().having(
        (e) => e.failure,
        'f',
        isA<NotConfiguredFailure>(),
      ),
    );
    expect(
      await r.loadPriceHistory('bitcoin', days: 7),
      isA<Err<List<PricePoint>>>(),
    );
  });
}
