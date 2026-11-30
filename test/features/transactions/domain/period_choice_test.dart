import 'package:extrato_financeiro/core/time/calendar_day.dart';
import 'package:extrato_financeiro/core/time/local_calendar.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/period_choice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const saoPaulo = FixedOffsetCalendar(Duration(hours: -3));
  // 28/11 01:00 UTC ainda é 27/11 em São Paulo.
  final madrugadaUtc = DateTime.utc(2026, 11, 28, 1);

  test('tudo não restringe', () {
    expect(const AllTime().resolve(saoPaulo, madrugadaUtc), isNull);
  });

  test('últimos 7 dias contam hoje no fuso local', () {
    final range = const LastDays(7).resolve(saoPaulo, madrugadaUtc);

    expect(range.start, DateTime.utc(2026, 11, 21, 3));
    expect(range.end, DateTime.utc(2026, 11, 28, 3));
  });

  test('personalizado cobre do início do primeiro ao fim do último dia', () {
    final range = CustomDays(
      CalendarDay(2026, 11, 1),
      CalendarDay(2026, 11, 1),
    ).resolve(saoPaulo, madrugadaUtc);

    expect(range.start, DateTime.utc(2026, 11, 1, 3));
    expect(range.end, DateTime.utc(2026, 11, 2, 3));
  });

  test('personalizado invertido é rejeitado', () {
    expect(
      () => CustomDays(CalendarDay(2026, 11, 2), CalendarDay(2026, 11, 1)),
      throwsArgumentError,
    );
  });

  test('igualdade por valor', () {
    expect(const LastDays(7), const LastDays(7));
    expect(const LastDays(7), isNot(const LastDays(30)));
    expect(
      CustomDays(CalendarDay(2026, 1, 1), CalendarDay(2026, 1, 2)),
      CustomDays(CalendarDay(2026, 1, 1), CalendarDay(2026, 1, 2)),
    );
    expect(const AllTime(), const AllTime());
  });
}
