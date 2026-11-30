import '../domain/entities/crypto_wallet.dart';

/// Carteira fictícia: as quantidades são do app, as cotações vêm da CoinGecko.
const demoWallet = [
  CryptoHolding(
    coinId: 'bitcoin',
    symbol: 'BTC',
    name: 'Bitcoin',
    units: 1250000, // 0,0125 BTC
  ),
  CryptoHolding(
    coinId: 'ethereum',
    symbol: 'ETH',
    name: 'Ethereum',
    units: 35000000, // 0,35 ETH
  ),
  CryptoHolding(
    coinId: 'solana',
    symbol: 'SOL',
    name: 'Solana',
    units: 420000000, // 4,2 SOL
  ),
];
