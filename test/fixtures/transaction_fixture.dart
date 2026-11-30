import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';

int _seq = 0;

Transaction tx({
  required int cents,
  TransactionType type = TransactionType.income,
  TransactionStatus status = TransactionStatus.completed,
  DateTime? at,
  String? id,
}) => Transaction(
  id: id ?? 'tx-${_seq++}',
  description: 'Transação de teste',
  amount: Money(cents),
  type: type,
  status: status,
  occurredAt: at ?? DateTime.utc(2026, 11, 15, 12),
);
