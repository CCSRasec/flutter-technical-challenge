import 'package:extrato_financeiro/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money', () {
    test('soma dez centavos mil vezes sem perder precisão', () {
      final values = List.filled(1000, const Money(10));

      expect(Money.sum(values), const Money(10000));
    });

    test('soma de lista vazia é zero', () {
      expect(Money.sum(const []), Money.zero);
    });

    test('soma e subtração mantêm o sinal', () {
      const entrada = Money(15000);
      const saida = Money(4250);

      expect(entrada + saida, const Money(19250));
      expect(saida - entrada, const Money(-10750));
    });

    test('negação e valor absoluto', () {
      expect(-const Money(500), const Money(-500));
      expect(const Money(-500).abs(), const Money(500));
      expect(const Money(500).abs(), const Money(500));
    });

    test('identifica zero, negativo e positivo', () {
      expect(Money.zero.isZero, isTrue);
      expect(Money.zero.isNegative, isFalse);
      expect(Money.zero.isPositive, isFalse);
      expect(const Money(-1).isNegative, isTrue);
      expect(const Money(1).isPositive, isTrue);
    });

    test('comparações respeitam os limites', () {
      const menor = Money(100);
      const maior = Money(101);

      expect(menor < maior, isTrue);
      expect(maior < menor, isFalse);
      expect(menor < const Money(100), isFalse);
      expect(menor <= const Money(100), isTrue);
      expect(maior > menor, isTrue);
      expect(menor >= const Money(100), isTrue);
      expect(menor > const Money(100), isFalse);
    });

    test('dois valores com os mesmos centavos são iguais', () {
      // Instâncias const iguais são o mesmo objeto; sem const o teste exercita o ==.
      final outro = Money(int.parse('1999'));

      expect(const Money(1999), outro);
      expect(const Money(1999).hashCode, outro.hashCode);
      expect(const Money(1999), isNot(const Money(2000)));
    });

    test('ordena do menor para o maior', () {
      final values = [const Money(300), const Money(-50), const Money(100)]
        ..sort();

      expect(values, const [Money(-50), Money(100), Money(300)]);
    });
  });
}
