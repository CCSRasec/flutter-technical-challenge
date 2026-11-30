/// Configuração vinda de `--dart-define-from-file=env.json`.
///
/// `dart-define` não é cofre: o valor fica no binário. Serve para manter a
/// chave fora do Git, não para escondê-la de quem tem o APK.
final class AppConfig {
  const AppConfig({required this.coinGeckoApiKey, this.backendFailureRate = 0});

  factory AppConfig.fromEnvironment() => AppConfig(
    coinGeckoApiKey: const String.fromEnvironment('COINGECKO_API_KEY').trim(),
    backendFailureRate: _rate(
      const String.fromEnvironment('BACKEND_FAILURE_RATE'),
    ),
  );

  final String coinGeckoApiKey;

  /// Chance de o backend simulado falhar, para demonstrar retry e cache.
  final double backendFailureRate;

  bool get hasCoinGeckoKey => coinGeckoApiKey.isNotEmpty;

  static double _rate(String raw) =>
      (double.tryParse(raw) ?? 0).clamp(0, 1).toDouble();
}
