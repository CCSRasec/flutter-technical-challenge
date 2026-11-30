import '../../../../core/time/calendar_day.dart';
import '../../../../core/time/local_calendar.dart';
import '../entities/transaction.dart';

final class DayGroup {
  const DayGroup({required this.day, required this.transactions});

  final CalendarDay day;
  final List<Transaction> transactions;
}

abstract final class TransactionGrouper {
  /// Agrupa pelo dia local, do mais recente para o mais antigo.
  static List<DayGroup> byDay(
    Iterable<Transaction> transactions,
    LocalCalendar calendar,
  ) {
    final groups = <CalendarDay, List<Transaction>>{};
    for (final t in transactions) {
      groups.putIfAbsent(calendar.dayOf(t.occurredAt), () => []).add(t);
    }

    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return [
      for (final day in days)
        DayGroup(
          day: day,
          transactions: List.unmodifiable(
            groups[day]!..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)),
          ),
        ),
    ];
  }
}
