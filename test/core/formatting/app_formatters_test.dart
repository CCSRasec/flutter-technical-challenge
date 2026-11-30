import 'package:extrato_financeiro/core/formatting/app_formatters.dart';
import 'package:extrato_financeiro/core/money/money.dart';
import 'package:extrato_financeiro/core/time/calendar_day.dart';
import 'package:extrato_financeiro/core/time/local_calendar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  final f = AppFormatters(const FixedOffsetCalendar(Duration(hours: -3)));

  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('dinheiro em pt-BR', () {
    test('milhar com ponto e centavos com vírgula', () {
      expect(f.money(const Money(123456789)), r'R$ 1.234.567,89');
    });

    test('centavos com dois dígitos e zero', () {
      expect(f.money(const Money(5)), r'R$ 0,05');
      expect(f.money(Money.zero), r'R$ 0,00');
    });

    test('negativo', () {
      expect(f.money(const Money(-1050)), r'-R$ 10,50');
    });

    test('com sinal explícito', () {
      expect(f.signedMoney(const Money(1050)), r'+ R$ 10,50');
      expect(f.signedMoney(const Money(-1050)), r'− R$ 10,50');
    });
  });

  group('datas no fuso local', () {
    test('hora exibida no fuso do calendário, não em UTC', () {
      expect(f.time(DateTime.utc(2026, 11, 28, 2, 30)), '23:30');
      expect(
        f.dateTime(DateTime.utc(2026, 11, 28, 2, 30)),
        '27/11/2026 às 23:30',
      );
    });

    test('cabeçalho de dia: hoje, ontem e data', () {
      final agora = DateTime.utc(2026, 11, 28, 15);

      expect(f.dayHeader(CalendarDay(2026, 11, 28), now: agora), 'Hoje');
      expect(f.dayHeader(CalendarDay(2026, 11, 27), now: agora), 'Ontem');
      expect(
        f.dayHeader(CalendarDay(2026, 11, 20), now: agora),
        'sex., 20 de nov.',
      );
    });
  });
}
