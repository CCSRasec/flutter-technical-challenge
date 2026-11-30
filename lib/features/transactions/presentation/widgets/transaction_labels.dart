import '../../domain/entities/transaction.dart';

extension TransactionStatusLabel on TransactionStatus {
  String get label => switch (this) {
    TransactionStatus.completed => 'Concluída',
    TransactionStatus.pending => 'Pendente',
    TransactionStatus.failed => 'Falhou',
    TransactionStatus.reversed => 'Estornada',
  };
}

extension TransactionTypeLabel on TransactionType {
  String get label => switch (this) {
    TransactionType.income => 'Entrada',
    TransactionType.expense => 'Saída',
  };
}
