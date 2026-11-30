import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/time/calendar_day.dart';
import 'package:extrato_financeiro/core/time/local_calendar.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:extrato_financeiro/features/transactions/domain/services/transaction_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fixtures/transaction_fixture.dart';

void main() {
  const saoPaulo = FixedOffsetCalendar(Duration(hours: -3));
  final first = CalendarDay(2026, 11, 22);
  final last = CalendarDay(2026, 11, 28);

  List<BucketSummary> serie(List<Transaction> ts, {int bucketDays = 1}) =>
      TransactionCalculator.series(
        ts,
        saoPaulo,
        first: first,
        last: last,
        bucketDays: bucketDays,
      );

  test('um trecho por dia, do mais antigo ao mais recente', () {
    final s = serie([]);

    expect(s, hasLength(7));
    expect(s.first.first, first);
    expect(s.last.last, last);
    expect(s.every((b) => b.summary == PeriodSummary.empty), isTrue);
  });

  test('transação cai no dia local, não no dia UTC', () {
    // 28/11 02:00 UTC = 27/11 23:00 em São Paulo.
    final s = serie([tx(cents: 700, at: DateTime.utc(2026, 11, 28, 2))]);

    expect(s[5].first, CalendarDay(2026, 11, 27));
    expect(s[5].summary.income, const Money(700));
    expect(s[6].summary.income, Money.zero);
  });

  test('separa entradas e saídas e ignora o que não é concluída', () {
    final dia = DateTime.utc(2026, 11, 25, 15);
    final s = serie([
      tx(cents: 1000, at: dia),
      tx(cents: 300, type: TransactionType.expense, at: dia),
      tx(cents: 9999, status: TransactionStatus.pending, at: dia),
    ]);

    expect(
      s[3].summary,
      const PeriodSummary(income: Money(1000), expense: Money(300)),
    );
  });

  test('fora do intervalo não entra', () {
    final s = serie([
      tx(cents: 1, at: DateTime.utc(2026, 11, 22, 2)), // 21/11 local
      tx(cents: 1, at: DateTime.utc(2026, 11, 29, 3)), // 29/11 local
    ]);

    expect(s.every((b) => b.summary == PeriodSummary.empty), isTrue);
  });

  test('trechos de vários dias: o mais antigo fica com o resto', () {
    final s = serie([], bucketDays: 3);

    expect(s.map((b) => (b.first.day, b.last.day)), [
      (22, 22),
      (23, 25),
      (26, 28),
    ]);
  });

  test('bucketDays inválido é rejeitado', () {
    expect(() => serie([], bucketDays: 0), throwsArgumentError);
  });
}
