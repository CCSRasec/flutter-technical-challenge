import 'transaction.dart';

/// Tudo o que se sabe sobre as transações num dado momento.
final class TransactionSnapshot {
  TransactionSnapshot({
    required List<Transaction> transactions,
    required this.syncedAt,
    required this.isStale,
  }) : transactions = List.unmodifiable(transactions);

  /// Da mais recente para a mais antiga.
  final List<Transaction> transactions;

  /// Instante UTC da última sincronização com o servidor.
  final DateTime syncedAt;

  /// Verdadeiro quando os dados vieram do cache porque o servidor falhou.
  final bool isStale;

  TransactionSnapshot markStale() => TransactionSnapshot(
    transactions: transactions,
    syncedAt: syncedAt,
    isStale: true,
  );
}
