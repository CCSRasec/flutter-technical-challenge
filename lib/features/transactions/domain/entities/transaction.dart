import '../../../../core/money/money.dart';

enum TransactionType { income, expense }

enum TransactionStatus { completed, pending, failed, reversed }

final class Transaction {
  const Transaction({
    required this.id,
    required this.description,
    required this.amount,
    required this.type,
    required this.status,
    required this.occurredAt,
    this.metadata = const {},
  });

  final String id;
  final String description;

  /// Sempre positivo; o sentido vem de [type].
  final Money amount;
  final TransactionType type;
  final TransactionStatus status;

  /// Instante em UTC.
  final DateTime occurredAt;
  final Map<String, String> metadata;

  bool get affectsBalance => status == TransactionStatus.completed;

  Money get signedAmount => switch (type) {
    TransactionType.income => amount,
    TransactionType.expense => -amount,
  };

  // Entidade: duas transações são a mesma se o id é o mesmo.
  @override
  bool operator ==(Object other) => other is Transaction && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
