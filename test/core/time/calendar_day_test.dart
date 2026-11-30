import 'package:extrato_financeiro/core/time/calendar_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normaliza dia fora do mês', () {
    expect(CalendarDay(2026, 11, 31), CalendarDay(2026, 12, 1));
  });

  test('next atravessa fim de mês e de ano', () {
    expect(CalendarDay(2026, 11, 30).next(), CalendarDay(2026, 12, 1));
    expect(CalendarDay(2026, 12, 31).next(), CalendarDay(2027, 1, 1));
  });

  test('next respeita ano bissexto', () {
    expect(CalendarDay(2028, 2, 28).next(), CalendarDay(2028, 2, 29));
    expect(CalendarDay(2026, 2, 28).next(), CalendarDay(2026, 3, 1));
  });

  test('ordena por ano, depois mês, depois dia', () {
    final dias = [
      CalendarDay(2026, 12, 1),
      CalendarDay(2025, 12, 31),
      CalendarDay(2026, 11, 30),
    ]..sort();

    expect(dias, [
      CalendarDay(2025, 12, 31),
      CalendarDay(2026, 11, 30),
      CalendarDay(2026, 12, 1),
    ]);
  });
}
