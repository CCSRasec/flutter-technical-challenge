import 'calendar_day.dart';
import 'date_range.dart';

/// Traduz instantes UTC para o calendário de quem usa o app.
///
/// É uma abstração para que os testes não dependam do fuso da máquina.
abstract interface class LocalCalendar {
  CalendarDay dayOf(DateTime utc);

  /// Instante UTC em que [day] começa no fuso local.
  DateTime startOfDay(CalendarDay day);

  /// Data e hora de parede no fuso local, só para exibir.
  DateTime wallClockOf(DateTime utc);
}

extension LocalCalendarRanges on LocalCalendar {
  /// Do início de [first] ao início do dia seguinte a [last], no fuso local.
  DateRange rangeOfDays(CalendarDay first, CalendarDay last) =>
      DateRange(start: startOfDay(first), end: startOfDay(last.next()));

  /// Os últimos [days] dias, contando hoje.
  DateRange lastDays(int days, DateTime now) {
    final today = dayOf(now);
    return rangeOfDays(today.addDays(1 - days), today);
  }
}

final class DeviceCalendar implements LocalCalendar {
  const DeviceCalendar();

  @override
  CalendarDay dayOf(DateTime utc) {
    final local = utc.toLocal();
    return CalendarDay(local.year, local.month, local.day);
  }

  @override
  DateTime startOfDay(CalendarDay day) =>
      DateTime(day.year, day.month, day.day).toUtc();

  @override
  DateTime wallClockOf(DateTime utc) => utc.toLocal();
}

/// Fuso com deslocamento fixo, sem horário de verão.
final class FixedOffsetCalendar implements LocalCalendar {
  const FixedOffsetCalendar(this.offset);

  final Duration offset;

  @override
  CalendarDay dayOf(DateTime utc) {
    final shifted = utc.toUtc().add(offset);
    return CalendarDay(shifted.year, shifted.month, shifted.day);
  }

  @override
  DateTime startOfDay(CalendarDay day) =>
      DateTime.utc(day.year, day.month, day.day).subtract(offset);

  @override
  DateTime wallClockOf(DateTime utc) => utc.toUtc().add(offset);
}
