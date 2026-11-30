import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/features/transactions/data/dtos/transaction_dto.dart';
import 'package:extrato_financeiro/features/transactions/data/mappers/transaction_mapper.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionDto dto({
  String id = 'tx_001',
  String description = 'Pix recebido',
  int amount = 105075,
  String direction = 'credit',
  String status = 'settled',
  String createdAt = '2026-11-30T23:30:00-03:00',
}) => TransactionDto(
  id: id,
  description: description,
  amount: amount,
  direction: direction,
  status: status,
  createdAt: createdAt,
  metadata: const {'channel': 'pix'},
);

void main() {
  test('converte um DTO válido na entidade', () {
    final t = TransactionMapper.toEntity(dto());

    expect(t.id, 'tx_001');
    expect(t.description, 'Pix recebido');
    expect(t.amount, const Money(105075));
    expect(t.type, TransactionType.income);
    expect(t.status, TransactionStatus.completed);
    expect(t.metadata, {'channel': 'pix'});
  });

  test('data com fuso vira o instante UTC correspondente', () {
    final t = TransactionMapper.toEntity(dto());

    expect(t.occurredAt, DateTime.utc(2026, 12, 1, 2, 30));
    expect(t.occurredAt.isUtc, isTrue);
  });

  test('traduz cada direção do backend', () {
    expect(
      TransactionMapper.toEntity(dto(direction: 'credit')).type,
      TransactionType.income,
    );
    expect(
      TransactionMapper.toEntity(dto(direction: 'debit')).type,
      TransactionType.expense,
    );
  });

  test('traduz cada status do backend', () {
    TransactionStatus statusDe(String s) =>
        TransactionMapper.toEntity(dto(status: s)).status;

    expect(statusDe('settled'), TransactionStatus.completed);
    expect(statusDe('pending'), TransactionStatus.pending);
    expect(statusDe('failed'), TransactionStatus.failed);
    expect(statusDe('reversed'), TransactionStatus.reversed);
  });

  test('remove espaços nas pontas do id e da descrição', () {
    final t = TransactionMapper.toEntity(
      dto(id: '  tx_009 ', description: '  Mercado  '),
    );

    expect(t.id, 'tx_009');
    expect(t.description, 'Mercado');
  });

  test('aceita valor zero', () {
    expect(TransactionMapper.toEntity(dto(amount: 0)).amount, Money.zero);
  });

  group('rejeita', () {
    void rejeita(TransactionDto invalido) => expect(
      () => TransactionMapper.toEntity(invalido),
      throwsFormatException,
    );

    test('valor negativo', () => rejeita(dto(amount: -1)));
    test('direção desconhecida', () => rejeita(dto(direction: 'transfer')));
    test('status desconhecido', () => rejeita(dto(status: 'SETTLED')));
    test('id vazio ou só espaços', () => rejeita(dto(id: '   ')));
    test('descrição vazia', () => rejeita(dto(description: ' ')));
    test('data ilegível', () => rejeita(dto(createdAt: 'ontem')));
    test('data sem fuso', () => rejeita(dto(createdAt: '2026-11-30T23:30:00')));
  });
}
