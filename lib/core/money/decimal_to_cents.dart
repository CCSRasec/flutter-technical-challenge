/// Converte números decimais vindos de fora (JSON) para centavos.
///
/// Parte da representação decimal do número, nunca de `valor * 100`:
/// `1.005 * 100` dá `100.49999999999999` em `double`.
///
/// Arredondamento meio-para-par (bancário): exatamente na metade, vai para o
/// centavo par. 0,125 → 0,12 e 0,135 → 0,14. Não puxa a soma para cima.
abstract final class DecimalToCents {
  static final _pattern = RegExp(
    r'^(-?)(\d+)(?:\.(\d+))?(?:e([+-]?\d+))?$',
    caseSensitive: false,
  );

  /// JSON entrega `int` quando o número não tem casa decimal.
  static int fromNum(num value) =>
      value is int ? fromDecimalString('$value') : fromDouble(value.toDouble());

  static int fromDouble(double value) {
    if (!value.isFinite) {
      throw const FormatException('Valor numérico não finito');
    }
    return fromDecimalString(value.toString());
  }

  static int fromDecimalString(String raw) {
    final match = _pattern.firstMatch(raw.trim());
    if (match == null) throw FormatException('Número inválido: "$raw"');

    final negative = match[1] == '-';
    final integerDigits = match[2]!;
    var digits = integerDigits + (match[3] ?? '');

    // Posição da vírgula depois de deslocar duas casas (reais → centavos).
    var cut = integerDigits.length + int.parse(match[4] ?? '0') + 2;
    if (cut < 0) {
      digits = '0' * -cut + digits;
      cut = 0;
    }
    if (cut > digits.length) digits = digits.padRight(cut, '0');

    var cents = BigInt.parse(cut == 0 ? '0' : digits.substring(0, cut));
    final rest = digits.substring(cut);

    if (_roundsUp(rest, cents.isOdd)) cents += BigInt.one;
    if (negative) cents = -cents;

    if (!cents.isValidInt) {
      throw FormatException('Valor fora do limite: "$raw"');
    }
    return cents.toInt();
  }

  static bool _roundsUp(String rest, bool lastIsOdd) {
    if (rest.isEmpty) return false;
    final first = rest.codeUnitAt(0) - 0x30;
    if (first != 5) return first > 5;
    final aboveHalf = rest.substring(1).contains(RegExp('[1-9]'));
    return aboveHalf || lastIsOdd;
  }
}
