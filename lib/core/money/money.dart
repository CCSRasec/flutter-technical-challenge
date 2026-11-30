/// Valor monetário em centavos.
///
/// Nunca usamos `double` para dinheiro: a soma acumula erro de representação
/// binária (0.1 + 0.2 != 0.3).
final class Money implements Comparable<Money> {
  const Money(this.cents);

  static const zero = Money(0);

  final int cents;

  static Money sum(Iterable<Money> values) =>
      values.fold(zero, (total, value) => total + value);

  bool get isZero => cents == 0;
  bool get isNegative => cents < 0;
  bool get isPositive => cents > 0;

  Money abs() => isNegative ? -this : this;

  Money operator +(Money other) => Money(cents + other.cents);
  Money operator -(Money other) => Money(cents - other.cents);
  Money operator -() => Money(-cents);

  bool operator <(Money other) => cents < other.cents;
  bool operator <=(Money other) => cents <= other.cents;
  bool operator >(Money other) => cents > other.cents;
  bool operator >=(Money other) => cents >= other.cents;

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  @override
  String toString() => 'Money($cents)';
}
