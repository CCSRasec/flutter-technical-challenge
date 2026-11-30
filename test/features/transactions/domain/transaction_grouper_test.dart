import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/time/calendar_day.dart';
import 'package:extrato_financeiro/core/time/local_calendar.dart';
import 'package:extrato_financeiro/features/transactions/domain/services/transaction_calculator.dart';
import 'package:extrato_financeiro/features/transactions/domain/services/transaction_grouper.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fixtures/transaction_fixture.dart';

void main() {
  const saoPaulo = FixedOffsetCalendar(Duration(hours: -3));
  const utc = FixedOffsetCalendar(Duration.zero);

  final noite30 = tx(
    id: 'noite-30',
    cents: 100,
    at: DateTime.utc(2026, 12, 1, 2, 30),
  );
  final manha1 = tx(
    id: 'manha-1',
    cents: 200,
    at: DateTime.utc(2026, 12, 1, 12),
  );
  final tarde30 = tx(
    id: 'tarde-30',
    cents: 300,
    at: DateTime.utc(2026, 11, 30, 18),
  );

  group('byDay', () {
    test('23:30 local fica no dia local, não no dia UTC', () {
      final grupos = TransactionGrouper.byDay([noite30, manha1], saoPaulo);

      expect(grupos.map((g) => g.day), [
        CalendarDay(2026, 12, 1),
        CalendarDay(2026, 11, 30),
      ]);
      expect(grupos.last.transactions.single.id, 'noite-30');
    });

    test('o mesmo instante cai em outro dia se o fuso for outro', () {
      final grupos = TransactionGrouper.byDay([noite30, manha1], utc);

      expect(grupos.single.day, CalendarDay(2026, 12, 1));
      expect(grupos.single.transactions, hasLength(2));
    });

    test('dias e transações do mais recente para o mais antigo', () {
      final grupos = TransactionGrouper.byDay([
        tarde30,
        manha1,
        noite30,
      ], saoPaulo);

      expect(grupos.first.day, CalendarDay(2026, 12, 1));
      expect(grupos.last.transactions.map((t) => t.id), [
        'noite-30',
        'tarde-30',
      ]);
    });

    test('lista vazia não gera grupos', () {
      expect(TransactionGrouper.byDay(const [], saoPaulo), isEmpty);
    });
  });

  test('transação de 23:30 do último dia conta no mês local certo', () {
    final novembro = saoPaulo.rangeOfDays(
      CalendarDay(2026, 11, 1),
      CalendarDay(2026, 11, 30),
    );
    final dezembro = saoPaulo.rangeOfDays(
      CalendarDay(2026, 12, 1),
      CalendarDay(2026, 12, 31),
    );

    expect(
      TransactionCalculator.summarize([noite30], novembro).income,
      const Money(100),
    );
    expect(
      TransactionCalculator.summarize([noite30], dezembro).income,
      Money.zero,
    );
  });
}
