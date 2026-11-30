import '../../../../core/money/money.dart';
import '../../domain/entities/transaction.dart';
import '../dtos/transaction_dto.dart';

/// Traduz o vocabulário do backend para o do domínio e barra dado incoerente.
abstract final class TransactionMapper {
  static Transaction toEntity(TransactionDto dto) {
    final id = dto.id.trim();
    if (id.isEmpty) throw const FormatException('Transação sem id');

    final description = dto.description.trim();
    if (description.isEmpty) {
      throw FormatException('Transação $id sem descrição');
    }

    if (dto.amount < 0) {
      throw FormatException('Transação $id com valor negativo');
    }

    return Transaction(
      id: id,
      description: description,
      amount: Money(dto.amount),
      type: _type(dto.direction, id),
      status: _status(dto.status, id),
      occurredAt: _instant(dto.createdAt, id),
      metadata: dto.metadata,
    );
  }

  static TransactionType _type(String direction, String id) =>
      switch (direction) {
        'credit' => TransactionType.income,
        'debit' => TransactionType.expense,
        _ => throw FormatException('Transação $id com direção "$direction"'),
      };

  static TransactionStatus _status(String status, String id) =>
      switch (status) {
        'settled' => TransactionStatus.completed,
        'pending' => TransactionStatus.pending,
        'failed' => TransactionStatus.failed,
        'reversed' => TransactionStatus.reversed,
        _ => throw FormatException('Transação $id com status "$status"'),
      };

  static DateTime _instant(String raw, String id) {
    final parsed = DateTime.tryParse(raw);
    // Sem fuso explícito não dá para saber o instante real.
    if (parsed == null || !parsed.isUtc) {
      throw FormatException('Transação $id com data inválida ou sem fuso');
    }
    return parsed;
  }
}
