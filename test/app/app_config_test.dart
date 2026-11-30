import 'package:extrato_financeiro/app/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sem dart-define: sem chave e sem falhas simuladas', () {
    final config = AppConfig.fromEnvironment();

    expect(config.hasCoinGeckoKey, isFalse);
    expect(config.backendFailureRate, 0);
  });

  test('chave em branco conta como ausente', () {
    expect(const AppConfig(coinGeckoApiKey: '').hasCoinGeckoKey, isFalse);
    expect(const AppConfig(coinGeckoApiKey: 'abc').hasCoinGeckoKey, isTrue);
  });
}
