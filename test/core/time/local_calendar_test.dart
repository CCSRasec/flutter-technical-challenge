import 'package:extrato_financeiro/core/time/calendar_day.dart';
import 'package:extrato_financeiro/core/time/local_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const saoPaulo = FixedOffsetCalendar(Duration(hours: -3));

  group('FixedOffsetCalendar em UTC−3', () {
    test('02:30 UTC de 1º/dez ainda é 30/nov no horário local', () {
      expect(
        saoPaulo.dayOf(DateTime.utc(2026, 12, 1, 2, 30)),
        CalendarDay(2026, 11, 30),
      );
    });

    test('03:00 UTC de 1º/dez é exatamente o início de 1º/dez local', () {
      expect(
        saoPaulo.dayOf(DateTime.utc(2026, 12, 1, 3)),
        CalendarDay(2026, 12, 1),
      );
    });

    test('dia local começa às 03:00 UTC', () {
      expect(
        saoPaulo.startOfDay(CalendarDay(2026, 11, 30)),
        DateTime.utc(2026, 11, 30, 3),
      );
    });

    test('fuso positivo desloca para o outro lado', () {
      const toquio = FixedOffsetCalendar(Duration(hours: 9));

      expect(
        toquio.dayOf(DateTime.utc(2026, 11, 30, 15)),
        CalendarDay(2026, 12, 1),
      );
    });
  });

  group('rangeOfDays', () {
    final novembro = saoPaulo.rangeOfDays(
      CalendarDay(2026, 11, 1),
      CalendarDay(2026, 11, 30),
    );

    test('inclui 23:30 do último dia local', () {
      expect(novembro.contains(DateTime.utc(2026, 12, 1, 2, 30)), isTrue);
    });

    test('exclui 00:00 local do dia seguinte', () {
      expect(novembro.contains(DateTime.utc(2026, 12, 1, 3)), isFalse);
    });

    test('exclui 23:30 local da véspera do primeiro dia', () {
      expect(novembro.contains(DateTime.utc(2026, 11, 1, 2, 30)), isFalse);
    });

    test('um único dia vira um intervalo de 24 horas', () {
      final dia = saoPaulo.rangeOfDays(
        CalendarDay(2026, 11, 15),
        CalendarDay(2026, 11, 15),
      );

      expect(dia.end.difference(dia.start), const Duration(hours: 24));
    });
  });

  test('DeviceCalendar é coerente consigo mesmo em qualquer fuso', () {
    const device = DeviceCalendar();
    final instante = DateTime.utc(2026, 12, 1, 2, 30);
    final dia = device.dayOf(instante);

    expect(device.startOfDay(dia).isAfter(instante), isFalse);
    expect(device.startOfDay(dia.next()).isAfter(instante), isTrue);
  });
}
