import '../../../../core/money/money.dart';
import '../../../../core/time/calendar_day.dart';
import '../../../../core/time/date_range.dart';
import '../../../../core/time/local_calendar.dart';
import '../entities/transaction.dart';

final class PeriodSummary {
  const PeriodSummary({required this.income, required this.expense});

  static const empty = PeriodSummary(income: Money.zero, expense: Money.zero);

  final Money income;
  final Money expense;

  Money get net => income - expense;

  @override
  bool operator ==(Object other) =>
      other is PeriodSummary &&
      other.income == income &&
      other.expense == expense;

  @override
  int get hashCode => Object.hash(income, expense);

  @override
  String toString() => 'PeriodSummary(income: $income, expense: $expense)';
}

/// Totais de um trecho de dias consecutivos, para o gráfico.
final class BucketSummary {
  const BucketSummary({
    required this.first,
    required this.last,
    required this.summary,
  });

  final CalendarDay first;
  final CalendarDay last;
  final PeriodSummary summary;
}

/// Regras de saldo e totais. Só transações concluídas contam.
abstract final class TransactionCalculator {
  static Money balance(Iterable<Transaction> transactions) => Money.sum(
    transactions.where((t) => t.affectsBalance).map((t) => t.signedAmount),
  );

  static PeriodSummary summarize(
    Iterable<Transaction> transactions,
    DateRange period,
  ) {
    var income = Money.zero;
    var expense = Money.zero;

    for (final t in transactions) {
      if (!t.affectsBalance || !period.contains(t.occurredAt)) continue;

      switch (t.type) {
        case TransactionType.income:
          income += t.amount;
        case TransactionType.expense:
          expense += t.amount;
      }
    }

    return PeriodSummary(income: income, expense: expense);
  }

  /// Divide [first]..[last] em trechos de [bucketDays] dias, do mais antigo
  /// para o mais recente. Se não dividir certo, o trecho mais antigo é menor.
  static List<BucketSummary> series(
    Iterable<Transaction> transactions,
    LocalCalendar calendar, {
    required CalendarDay first,
    required CalendarDay last,
    int bucketDays = 1,
  }) {
    if (bucketDays < 1) throw ArgumentError.value(bucketDays, 'bucketDays');

    final bounds = <(CalendarDay, CalendarDay)>[];
    for (var end = last; end.compareTo(first) >= 0;) {
      final candidate = end.addDays(1 - bucketDays);
      final start = candidate.compareTo(first) < 0 ? first : candidate;
      bounds.add((start, end));
      end = start.addDays(-1);
    }
    final ordered = bounds.reversed.toList();

    final bucketOfDay = <CalendarDay, int>{};
    for (final (i, (start, end)) in ordered.indexed) {
      for (var day = start; day.compareTo(end) <= 0; day = day.next()) {
        bucketOfDay[day] = i;
      }
    }

    final income = List.filled(ordered.length, Money.zero);
    final expense = List.filled(ordered.length, Money.zero);
    for (final t in transactions) {
      if (!t.affectsBalance) continue;
      final i = bucketOfDay[calendar.dayOf(t.occurredAt)];
      if (i == null) continue;
      switch (t.type) {
        case TransactionType.income:
          income[i] += t.amount;
        case TransactionType.expense:
          expense[i] += t.amount;
      }
    }

    return [
      for (final (i, (start, end)) in ordered.indexed)
        BucketSummary(
          first: start,
          last: end,
          summary: PeriodSummary(income: income[i], expense: expense[i]),
        ),
    ];
  }
}
