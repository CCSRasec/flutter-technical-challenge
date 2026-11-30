import 'package:material_ui/material_ui.dart';

/// Cores de entrada e saída com contraste próprio em cada tema.
@immutable
final class MoneyColors extends ThemeExtension<MoneyColors> {
  const MoneyColors({required this.income, required this.expense});

  final Color income;
  final Color expense;

  static MoneyColors of(BuildContext context) =>
      Theme.of(context).extension<MoneyColors>()!;

  @override
  MoneyColors copyWith({Color? income, Color? expense}) => MoneyColors(
    income: income ?? this.income,
    expense: expense ?? this.expense,
  );

  @override
  MoneyColors lerp(MoneyColors? other, double t) => other == null
      ? this
      : MoneyColors(
          income: Color.lerp(income, other.income, t)!,
          expense: Color.lerp(expense, other.expense, t)!,
        );
}

abstract final class AppTheme {
  static const _seed = Color(0xFF00695C);

  static ThemeData light() => _build(
    Brightness.light,
    const MoneyColors(income: Color(0xFF1B6E2E), expense: Color(0xFFB3261E)),
  );

  static ThemeData dark() => _build(
    Brightness.dark,
    const MoneyColors(income: Color(0xFF7DDC8E), expense: Color(0xFFFFB4AB)),
  );

  static ThemeData _build(Brightness brightness, MoneyColors money) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      extensions: [money],
      cardTheme: const CardThemeData(margin: EdgeInsets.zero),
    );
  }
}
