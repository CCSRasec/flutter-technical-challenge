import 'package:extrato_financeiro/core/money/decimal_to_cents.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DecimalToCents.fromDouble', () {
    test('valor com duas casas é exato', () {
      expect(DecimalToCents.fromDouble(345678.12), 34567812);
    });

    test('1.005 vira 100 (meio-para-par), não 100.4999 truncado errado', () {
      // `1.005 * 100` em double dá 100.49999999999999.
      expect(DecimalToCents.fromDouble(1.005), 100);
      expect(DecimalToCents.fromDouble(1.015), 102);
    });

    test('exatamente na metade vai para o centavo par', () {
      expect(DecimalToCents.fromDecimalString('0.125'), 12);
      expect(DecimalToCents.fromDecimalString('0.135'), 14);
      expect(DecimalToCents.fromDecimalString('2.5'), 250);
    });

    test('acima da metade sobe, abaixo desce', () {
      expect(DecimalToCents.fromDecimalString('0.1251'), 13);
      expect(DecimalToCents.fromDecimalString('0.1249'), 12);
      expect(DecimalToCents.fromDecimalString('0.129'), 13);
    });

    test('inteiro e zero', () {
      expect(DecimalToCents.fromDouble(42), 4200);
      expect(DecimalToCents.fromDouble(0), 0);
    });

    test('notação científica pequena e grande', () {
      expect(DecimalToCents.fromDouble(1e-7), 0);
      expect(DecimalToCents.fromDecimalString('5e-3'), 0);
      expect(DecimalToCents.fromDecimalString('5.1e-3'), 1);
      expect(DecimalToCents.fromDouble(1.5e21 / 1e9), 150000000000000);
      expect(DecimalToCents.fromDecimalString('1.2345E3'), 123450);
    });

    test('negativo arredonda pelo módulo', () {
      expect(DecimalToCents.fromDecimalString('-0.125'), -12);
      expect(DecimalToCents.fromDecimalString('-0.126'), -13);
    });

    test('não finito ou texto inválido é FormatException', () {
      expect(
        () => DecimalToCents.fromDouble(double.nan),
        throwsFormatException,
      );
      expect(
        () => DecimalToCents.fromDouble(double.infinity),
        throwsFormatException,
      );
      expect(
        () => DecimalToCents.fromDecimalString('12,50'),
        throwsFormatException,
      );
    });

    test('fora do limite de int é FormatException', () {
      expect(
        () => DecimalToCents.fromDecimalString('1e30'),
        throwsFormatException,
      );
    });
  });
}
