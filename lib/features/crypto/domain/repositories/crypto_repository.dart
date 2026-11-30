import '../../../../core/result/result.dart';
import '../entities/crypto_wallet.dart';

abstract interface class CryptoRepository {
  Future<Result<CryptoWallet>> loadWallet({bool forceRefresh = false});

  /// Do ponto mais antigo para o mais recente.
  Future<Result<List<PricePoint>>> loadPriceHistory(
    String coinId, {
    required int days,
  });
}
