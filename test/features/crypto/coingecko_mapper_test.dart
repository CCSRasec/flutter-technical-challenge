import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/features/crypto/data/dtos/coingecko_dtos.dart';
import 'package:extrato_financeiro/features/crypto/data/mappers/coingecko_mapper.dart';
import 'package:extrato_financeiro/features/crypto/domain/entities/crypto_wallet.dart';
import 'package:flutter_test/flutter_test.dart';

const _btc = CryptoHolding(
  coinId: 'bitcoin',
  symbol: 'BTC',
  name: 'Bitcoin',
  units: 1250000,
);
const _eth = CryptoHolding(
  coinId: 'ethereum',
  symbol: 'ETH',
  name: 'Ethereum',
  units: 100000000,
);

void main() {
  group('SimplePriceDto', () {
    test('lê a cotação em BRL de cada moeda pedida', () {
      final dto = SimplePriceDto.fromJson(
        {
          'bitcoin': {'brl': 400000.5},
          'ethereum': {'brl': 15000},
        },
        ['bitcoin', 'ethereum'],
      );

      expect(dto.brlByCoin, {'bitcoin': 400000.5, 'ethereum': 15000});
    });

    test('moeda ausente ou com tipo errado é FormatException', () {
      expect(
        () => SimplePriceDto.fromJson({'bitcoin': {}}, ['bitcoin']),
        throwsFormatException,
      );
      expect(
        () => SimplePriceDto.fromJson(
          {
            'bitcoin': {'brl': '400000'},
          },
          ['bitcoin'],
        ),
        throwsFormatException,
      );
    });
  });

  group('MarketChartDto', () {
    test('lê pares [ms, preço]', () {
      final dto = MarketChartDto.fromJson({
        'prices': [
          [1764000000000, 400000.1],
          [1764003600000, 401000],
        ],
      });

      expect(dto.prices, [(1764000000000, 400000.1), (1764003600000, 401000)]);
    });

    test('ponto malformado ou lista ausente é FormatException', () {
      expect(
        () => MarketChartDto.fromJson({
          'prices': [
            [1, 2, 3],
          ],
        }),
        throwsFormatException,
      );
      expect(() => MarketChartDto.fromJson({}), throwsFormatException);
    });
  });

  group('CoinGeckoMapper', () {
    test('converte cotação para centavos e calcula o valor da posição', () {
      final wallet = CoinGeckoMapper.toWallet(
        const SimplePriceDto({'bitcoin': 400000.125, 'ethereum': 15000}),
        const [_btc, _eth],
        DateTime.utc(2026, 11, 28, 15),
      );

      final btc = wallet.positions.first;
      expect(btc.unitPrice, const Money(40000012)); // ,125 → ,12 (par)
      expect(btc.value, const Money(500000)); // 400000,12 × 0,0125 = 5000,0015
      expect(wallet.positions.last.value, const Money(1500000));
      expect(wallet.total, const Money(2000000));
      expect(wallet.pricedAt, DateTime.utc(2026, 11, 28, 15));
    });

    test('cotação negativa é rejeitada', () {
      expect(
        () => CoinGeckoMapper.toWallet(
          const SimplePriceDto({'bitcoin': -1}),
          const [_btc],
          DateTime.utc(2026),
        ),
        throwsFormatException,
      );
    });

    test('histórico vira UTC e fica em ordem cronológica', () {
      final history = CoinGeckoMapper.toHistory(
        const MarketChartDto([(1764003600000, 2.5), (1764000000000, 1.005)]),
      );

      expect(history.map((p) => p.price), [const Money(100), const Money(250)]);
      expect(history.first.at.isUtc, isTrue);
      expect(history.first.at.millisecondsSinceEpoch, 1764000000000);
    });
  });
}
