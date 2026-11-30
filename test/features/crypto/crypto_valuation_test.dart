import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/features/crypto/domain/entities/crypto_wallet.dart';
import 'package:extrato_financeiro/features/crypto/domain/services/crypto_valuation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CryptoValuation.positionValue', () {
    test('quantidade fracionária exata', () {
      // R$ 400.000,00 × 0,0125 BTC = R$ 5.000,00
      expect(
        CryptoValuation.positionValue(const Money(40000000), 1250000, 8),
        const Money(500000),
      );
    });

    test('meio centavo exato vai para o par', () {
      // 1 centavo × 0,5 = 0,5 centavo → 0 (par); 3 × 0,5 = 1,5 → 2 (par).
      expect(
        CryptoValuation.positionValue(const Money(1), 50000000, 8),
        Money.zero,
      );
      expect(
        CryptoValuation.positionValue(const Money(3), 50000000, 8),
        const Money(2),
      );
    });

    test('acima da metade sobe, abaixo desce', () {
      expect(
        CryptoValuation.positionValue(const Money(1), 50000001, 8),
        const Money(1),
      );
      expect(
        CryptoValuation.positionValue(const Money(1), 49999999, 8),
        Money.zero,
      );
    });

    test('valores grandes não estouram (centavos × satoshis)', () {
      // R$ 1 bilhão por moeda × 21 milhões de moedas.
      expect(
        CryptoValuation.positionValue(
          const Money(100000000000),
          2100000000000000,
          8,
        ),
        const Money(2100000000000000000),
      );
    });

    test('quantidade zero vale zero', () {
      expect(
        CryptoValuation.positionValue(const Money(40000000), 0, 8),
        Money.zero,
      );
    });
  });

  test('total da carteira soma as posições', () {
    const h = CryptoHolding(coinId: 'x', symbol: 'X', name: 'X', units: 1);
    final wallet = CryptoWallet(
      pricedAt: DateTime.utc(2026),
      positions: const [
        WalletPosition(holding: h, unitPrice: Money(1), value: Money(150)),
        WalletPosition(holding: h, unitPrice: Money(1), value: Money(250)),
      ],
    );

    expect(wallet.total, const Money(400));
  });
}
