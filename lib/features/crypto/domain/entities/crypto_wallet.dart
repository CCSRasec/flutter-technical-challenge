import '../../../../core/money/money.dart';

/// Quantidade guardada em unidades inteiras de 10^-[decimals] da moeda,
/// como o satoshi do bitcoin. Sem `double` também aqui.
final class CryptoHolding {
  const CryptoHolding({
    required this.coinId,
    required this.symbol,
    required this.name,
    required this.units,
    this.decimals = 8,
  }) : assert(units >= 0);

  /// Id da CoinGecko (ex.: `bitcoin`).
  final String coinId;
  final String symbol;
  final String name;
  final int units;
  final int decimals;
}

final class WalletPosition {
  const WalletPosition({
    required this.holding,
    required this.unitPrice,
    required this.value,
  });

  final CryptoHolding holding;
  final Money unitPrice;
  final Money value;
}

final class CryptoWallet {
  CryptoWallet({
    required List<WalletPosition> positions,
    required this.pricedAt,
  }) : positions = List.unmodifiable(positions);

  final List<WalletPosition> positions;

  /// Instante UTC da cotação.
  final DateTime pricedAt;

  Money get total => Money.sum(positions.map((p) => p.value));
}

final class PricePoint {
  const PricePoint({required this.at, required this.price});

  /// Instante UTC.
  final DateTime at;
  final Money price;
}
