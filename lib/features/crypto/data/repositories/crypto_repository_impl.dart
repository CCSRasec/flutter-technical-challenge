import '../../../../core/network/in_flight.dart';
import '../../../../core/network/remote_guard.dart';
import '../../../../core/network/retry_policy.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/crypto_wallet.dart';
import '../../domain/repositories/crypto_repository.dart';
import '../datasources/coingecko_remote_data_source.dart';
import '../mappers/coingecko_mapper.dart';

/// Cotação muda devagar e o plano gratuito tem cota baixa: guarda em memória
/// por [ttl] e junta chamadas iguais em voo.
final class CryptoRepositoryImpl implements CryptoRepository {
  CryptoRepositoryImpl({
    required this._remote,
    required List<CryptoHolding> holdings,
    RetryPolicy? retry,
    DateTime Function()? now,
    this.ttl = const Duration(minutes: 1),
  }) : _holdings = List.unmodifiable(holdings),
       _retry = retry ?? RetryPolicy(),
       _now = now ?? (() => DateTime.now().toUtc());

  final CoinGeckoRemoteDataSource _remote;
  final List<CryptoHolding> _holdings;
  final RetryPolicy _retry;
  final DateTime Function() _now;
  final Duration ttl;

  final _walletFlight = InFlight<String, Result<CryptoWallet>>();
  final _historyFlight = InFlight<String, Result<List<PricePoint>>>();
  CryptoWallet? _wallet;
  final _history = <String, (DateTime, List<PricePoint>)>{};

  @override
  Future<Result<CryptoWallet>> loadWallet({bool forceRefresh = false}) async {
    final cached = _wallet;
    if (!forceRefresh && cached != null && _isFresh(cached.pricedAt)) {
      return Ok(cached);
    }
    return _walletFlight.run('wallet', () async {
      final result = await guardRemote(() async {
        final ids = [for (final h in _holdings) h.coinId];
        final dto = await _retry.run(() => _remote.fetchPrices(ids));
        return CoinGeckoMapper.toWallet(dto, _holdings, _now());
      });
      if (result case Ok(:final value)) _wallet = value;
      return result;
    });
  }

  @override
  Future<Result<List<PricePoint>>> loadPriceHistory(
    String coinId, {
    required int days,
  }) async {
    final key = '$coinId:$days';
    if (_history[key] case (final at, final points) when _isFresh(at)) {
      return Ok(points);
    }
    return _historyFlight.run(key, () async {
      final result = await guardRemote(() async {
        final dto = await _retry.run(
          () => _remote.fetchMarketChart(coinId, days: days),
        );
        return List<PricePoint>.unmodifiable(CoinGeckoMapper.toHistory(dto));
      });
      if (result case Ok(:final value)) _history[key] = (_now(), value);
      return result;
    });
  }

  bool _isFresh(DateTime at) => _now().difference(at) < ttl;
}

/// Sem chave configurada: o resto do app funciona, a carteira avisa.
final class UnavailableCryptoRepository implements CryptoRepository {
  const UnavailableCryptoRepository();

  @override
  Future<Result<CryptoWallet>> loadWallet({bool forceRefresh = false}) async =>
      const Err(NotConfiguredFailure());

  @override
  Future<Result<List<PricePoint>>> loadPriceHistory(
    String coinId, {
    required int days,
  }) async => const Err(NotConfiguredFailure());
}
