import '../../../../core/result/result.dart';
import '../entities/transaction_snapshot.dart';

abstract interface class TransactionRepository {
  /// Usa o cache enquanto ele é recente; [forceRefresh] vai sempre ao
  /// servidor. Se o servidor falhar e houver cache, devolve o cache com
  /// `isStale`.
  Future<Result<TransactionSnapshot>> load({bool forceRefresh = false});
}
