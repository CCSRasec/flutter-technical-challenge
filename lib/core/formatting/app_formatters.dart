import 'package:intl/intl.dart';

import '../money/money.dart';
import '../time/calendar_day.dart';
import '../time/local_calendar.dart';

/// Formatação pt-BR. Datas chegam em UTC e saem no fuso do [calendar].
final class AppFormatters {
  AppFormatters(this.calendar);

  final LocalCalendar calendar;

  static final _thousands = NumberFormat.decimalPattern('pt_BR');
  late final _dateTime = DateFormat("dd/MM/yyyy 'às' HH:mm", 'pt_BR');
  late final _time = DateFormat('HH:mm', 'pt_BR');
  late final _dayHeader = DateFormat("EEE, d 'de' MMM", 'pt_BR');
  late final _dayFull = DateFormat("d 'de' MMMM 'de' y", 'pt_BR');
  late final _shortDay = DateFormat('dd/MM', 'pt_BR');

  /// Só inteiros: os centavos nunca passam por `double`, nem para exibir.
  String money(Money value) {
    final cents = value.cents.abs();
    final reais = _thousands.format(cents ~/ 100);
    final rest = (cents % 100).toString().padLeft(2, '0');
    return '${value.isNegative ? '-' : ''}R\$ $reais,$rest';
  }

  /// Com sinal explícito: entrada e saída não dependem só de cor.
  String signedMoney(Money value) =>
      '${value.isNegative ? '−' : '+'} ${money(value.abs())}';

  String dateTime(DateTime utc) => _dateTime.format(calendar.wallClockOf(utc));

  String time(DateTime utc) => _time.format(calendar.wallClockOf(utc));

  String shortDay(CalendarDay day) => _shortDay.format(_asDate(day));

  String fullDay(CalendarDay day) => _dayFull.format(_asDate(day));

  String dayHeader(CalendarDay day, {required DateTime now}) {
    final today = calendar.dayOf(now);
    if (day == today) return 'Hoje';
    if (day == today.addDays(-1)) return 'Ontem';
    return _dayHeader.format(_asDate(day));
  }

  static DateTime _asDate(CalendarDay day) =>
      DateTime.utc(day.year, day.month, day.day);
}
