import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/time/date_range.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:extrato_financeiro/features/transactions/domain/services/transaction_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fixtures/transaction_fixture.dart';

const _expense = TransactionType.expense;

void main() {
  group('balance', () {
    test('lista vazia dá saldo zero', () {
      expect(TransactionCalculator.balance(const []), Money.zero);
    });

    test('entrada soma e saída subtrai', () {
      final saldo = TransactionCalculator.balance([
        tx(cents: 15000),
        tx(cents: 4250, type: _expense),
      ]);

      expect(saldo, const Money(10750));
    });

    test('saldo pode ficar negativo', () {
      final saldo = TransactionCalculator.balance([
        tx(cents: 1000),
        tx(cents: 2500, type: _expense),
      ]);

      expect(saldo, const Money(-1500));
    });

    test('pendente, falha e estornada não entram no saldo', () {
      final saldo = TransactionCalculator.balance([
        tx(cents: 15000),
        tx(cents: 99999, status: TransactionStatus.pending),
        tx(cents: 88888, status: TransactionStatus.failed),
        tx(cents: 77777, status: TransactionStatus.reversed),
        tx(cents: 66666, type: _expense, status: TransactionStatus.pending),
      ]);

      expect(saldo, const Money(15000));
    });

    test('dez mil transações somam sem perder precisão', () {
      final muitas = List.generate(10000, (_) => tx(cents: 1));

      expect(TransactionCalculator.balance(muitas), const Money(10000));
    });
  });

  group('summarize', () {
    final novembro = DateRange(
      start: DateTime.utc(2026, 11),
      end: DateTime.utc(2026, 12),
    );

    test('separa entradas e saídas e calcula o líquido', () {
      final resumo = TransactionCalculator.summarize([
        tx(cents: 15000),
        tx(cents: 2000),
        tx(cents: 4250, type: _expense),
      ], novembro);

      expect(resumo.income, const Money(17000));
      expect(resumo.expense, const Money(4250));
      expect(resumo.net, const Money(12750));
    });

    test('sem transações no período devolve tudo zerado', () {
      expect(
        TransactionCalculator.summarize(const [], novembro),
        PeriodSummary.empty,
      );
    });

    test('inclui transação no instante exato do início do período', () {
      final resumo = TransactionCalculator.summarize([
        tx(cents: 500, at: DateTime.utc(2026, 11)),
      ], novembro);

      expect(resumo.income, const Money(500));
    });

    test('exclui transação no instante exato do fim do período', () {
      final resumo = TransactionCalculator.summarize([
        tx(cents: 500, at: DateTime.utc(2026, 12)),
      ], novembro);

      expect(resumo, PeriodSummary.empty);
    });

    test('ignora transações fora do período', () {
      final resumo = TransactionCalculator.summarize([
        tx(cents: 300, at: DateTime.utc(2026, 10, 31, 23, 59)),
        tx(cents: 700, at: DateTime.utc(2026, 11, 10)),
        tx(cents: 900, type: _expense, at: DateTime.utc(2026, 12, 2)),
      ], novembro);

      expect(resumo.income, const Money(700));
      expect(resumo.expense, Money.zero);
    });

    test('só concluídas entram nos totais, como no saldo', () {
      final resumo = TransactionCalculator.summarize([
        tx(cents: 1000),
        tx(cents: 5000, status: TransactionStatus.pending),
        tx(cents: 300, type: _expense),
        tx(cents: 7000, type: _expense, status: TransactionStatus.reversed),
      ], novembro);

      expect(resumo.income, const Money(1000));
      expect(resumo.expense, const Money(300));
    });
  });

  group('Transaction', () {
    test('é identificada pelo id', () {
      final original = tx(cents: 100, id: 'abc');
      final atualizada = tx(
        cents: 100,
        id: 'abc',
        status: TransactionStatus.reversed,
      );

      expect(original, atualizada);
      expect({original, atualizada}, hasLength(1));
      expect(original, isNot(tx(cents: 100, id: 'xyz')));
    });
  });
}
