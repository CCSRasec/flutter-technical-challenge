import '../../../../core/time/calendar_day.dart';
import '../../../../core/time/date_range.dart';
import '../../../../core/time/local_calendar.dart';

/// Período escolhido pelo usuário, ainda em dias do calendário dele.
///
/// Só vira intervalo UTC na hora de filtrar, com o calendário e o relógio
/// injetados: "últimos 7 dias" de ontem não é o de hoje.
sealed class PeriodChoice {
  const PeriodChoice();

  DateRange? resolve(LocalCalendar calendar, DateTime now);
}

final class AllTime extends PeriodChoice {
  const AllTime();

  @override
  DateRange? resolve(LocalCalendar calendar, DateTime now) => null;

  @override
  bool operator ==(Object other) => other is AllTime;

  @override
  int get hashCode => (AllTime).hashCode;
}

final class LastDays extends PeriodChoice {
  const LastDays(this.days) : assert(days > 0);

  final int days;

  @override
  DateRange resolve(LocalCalendar calendar, DateTime now) =>
      calendar.lastDays(days, now);

  @override
  bool operator ==(Object other) => other is LastDays && other.days == days;

  @override
  int get hashCode => days.hashCode;
}

final class CustomDays extends PeriodChoice {
  CustomDays(this.first, this.last) {
    if (last < first) {
      throw ArgumentError('O último dia vem antes do primeiro');
    }
  }

  final CalendarDay first;
  final CalendarDay last;

  @override
  DateRange resolve(LocalCalendar calendar, DateTime now) =>
      calendar.rangeOfDays(first, last);

  @override
  bool operator ==(Object other) =>
      other is CustomDays && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);
}

extension on CalendarDay {
  bool operator <(CalendarDay other) => compareTo(other) < 0;
}
