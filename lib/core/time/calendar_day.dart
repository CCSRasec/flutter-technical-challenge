/// Um dia do calendário, sem hora e sem fuso.
final class CalendarDay implements Comparable<CalendarDay> {
  const CalendarDay._(this.year, this.month, this.day);

  /// Normaliza datas fora do limite: (2026, 11, 31) vira 1º de dezembro.
  factory CalendarDay(int year, int month, int day) {
    final normalized = DateTime.utc(year, month, day);
    return CalendarDay._(normalized.year, normalized.month, normalized.day);
  }

  final int year;
  final int month;
  final int day;

  CalendarDay next() => addDays(1);

  CalendarDay addDays(int days) => CalendarDay(year, month, day + days);

  @override
  int compareTo(CalendarDay other) =>
      Comparable.compare(_ordinal, other._ordinal);

  int get _ordinal => year * 10000 + month * 100 + day;

  @override
  bool operator ==(Object other) =>
      other is CalendarDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      'CalendarDay($year-${'$month'.padLeft(2, '0')}-${'$day'.padLeft(2, '0')})';
}
