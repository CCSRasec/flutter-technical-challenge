import '../../../../core/money/decimal_to_cents.dart';
import '../../../../core/money/money.dart';
import '../../domain/entities/crypto_wallet.dart';
import '../../domain/services/crypto_valuation.dart';
import '../dtos/coingecko_dtos.dart';

/// Único ponto em que o `double` da CoinGecko vira dinheiro.
abstract final class CoinGeckoMapper {
  static CryptoWallet toWallet(
    SimplePriceDto dto,
    List<CryptoHolding> holdings,
    DateTime pricedAt,
  ) => CryptoWallet(
    pricedAt: pricedAt,
    positions: [
      for (final holding in holdings)
        _position(holding, dto.brlByCoin[holding.coinId]),
    ],
  );

  static List<PricePoint> toHistory(MarketChartDto dto) => [
    for (final (ms, price) in dto.prices)
      PricePoint(
        at: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
        price: _money(price),
      ),
  ]..sort((a, b) => a.at.compareTo(b.at));

  static WalletPosition _position(CryptoHolding holding, num? price) {
    if (price == null) {
      throw FormatException('Cotação ausente para "${holding.coinId}"');
    }
    final unitPrice = _money(price);
    return WalletPosition(
      holding: holding,
      unitPrice: unitPrice,
      value: CryptoValuation.positionValue(
        unitPrice,
        holding.units,
        holding.decimals,
      ),
    );
  }

  static Money _money(num price) {
    final cents = DecimalToCents.fromNum(price);
    if (cents < 0) throw const FormatException('Cotação negativa');
    return Money(cents);
  }
}
