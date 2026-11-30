import '../../../../core/money/money.dart';

abstract final class CryptoValuation {
  /// Preço unitário × quantidade, em centavos, com meio-para-par.
  ///
  /// Conta em `BigInt`: centavos × satoshis estoura `int` com facilidade.
  static Money positionValue(Money unitPrice, int units, int decimals) {
    final product = BigInt.from(unitPrice.cents) * BigInt.from(units);
    final divisor = BigInt.from(10).pow(decimals);

    var quotient = product ~/ divisor;
    final twiceRemainder = product.remainder(divisor).abs() * BigInt.two;
    if (twiceRemainder > divisor ||
        (twiceRemainder == divisor && quotient.isOdd)) {
      quotient += product.isNegative ? -BigInt.one : BigInt.one;
    }
    return Money(quotient.toInt());
  }
}
