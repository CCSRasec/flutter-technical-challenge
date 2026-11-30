/// Resposta de `/simple/price?vs_currencies=brl`: `{"bitcoin": {"brl": 1.0}}`.
final class SimplePriceDto {
  const SimplePriceDto(this.brlByCoin);

  factory SimplePriceDto.fromJson(
    Map<String, Object?> json,
    Iterable<String> coinIds,
  ) => SimplePriceDto({
    for (final id in coinIds)
      id: switch (json[id]) {
        {'brl': final num price} => price,
        _ => throw FormatException('Cotação ausente para "$id"'),
      },
  });

  final Map<String, num> brlByCoin;
}

/// Resposta de `/coins/{id}/market_chart`: `{"prices": [[ms, preço], ...]}`.
final class MarketChartDto {
  const MarketChartDto(this.prices);

  factory MarketChartDto.fromJson(Map<String, Object?> json) {
    if (json case {'prices': final List<Object?> raw}) {
      return MarketChartDto([
        for (final point in raw)
          switch (point) {
            [final num ms, final num price] => (ms.toInt(), price),
            _ => throw const FormatException('Ponto do gráfico inválido'),
          },
      ]);
    }
    throw const FormatException('Resposta sem a lista "prices"');
  }

  /// (milissegundos desde a época em UTC, preço em reais).
  final List<(int, num)> prices;
}
