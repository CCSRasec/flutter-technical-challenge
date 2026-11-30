import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Barras de entrada e saída lado a lado. Recebe centavos (inteiros) e só
/// converte para pixel na pintura.
class IncomeExpenseBarChart extends StatelessWidget {
  const IncomeExpenseBarChart({
    super.key,
    required this.income,
    required this.expense,
    required this.incomeColor,
    required this.expenseColor,
    required this.semanticLabel,
  }) : assert(income.length == expense.length);

  final List<int> income;
  final List<int> expense;
  final Color incomeColor;
  final Color expenseColor;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    image: true,
    child: SizedBox(
      height: 140,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarPainter(
          income: income,
          expense: expense,
          incomeColor: incomeColor,
          expenseColor: expenseColor,
          axisColor: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
    ),
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.income,
    required this.expense,
    required this.incomeColor,
    required this.expenseColor,
    required this.axisColor,
  });

  final List<int> income;
  final List<int> expense;
  final Color incomeColor;
  final Color expenseColor;
  final Color axisColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = axisColor
        ..strokeWidth = 1,
    );
    if (income.isEmpty) return;

    final maxValue = [...income, ...expense].fold(0, math.max);
    if (maxValue == 0) return;

    final slot = size.width / income.length;
    final barWidth = math.max(1.0, slot * 0.35);
    final incomePaint = Paint()..color = incomeColor;
    final expensePaint = Paint()..color = expenseColor;

    for (var i = 0; i < income.length; i++) {
      final left = i * slot + slot * 0.1;
      _bar(canvas, size, left, barWidth, income[i] / maxValue, incomePaint);
      _bar(
        canvas,
        size,
        left + barWidth,
        barWidth,
        expense[i] / maxValue,
        expensePaint,
      );
    }
  }

  void _bar(
    Canvas canvas,
    Size size,
    double left,
    double width,
    double ratio,
    Paint paint,
  ) {
    if (ratio <= 0) return;
    final height = size.height * ratio;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(left, size.height - height, width, height),
        topLeft: const Radius.circular(2),
        topRight: const Radius.circular(2),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.income != income ||
      old.expense != expense ||
      old.incomeColor != incomeColor ||
      old.expenseColor != expenseColor;
}

class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    required this.semanticLabel,
  });

  final List<int> values;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    image: true,
    child: SizedBox(
      height: 56,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparklinePainter(values: values, color: color),
      ),
    ),
  );
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values, required this.color});

  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final range = math.max(1, maxValue - minValue);
    final step = size.width / (values.length - 1);

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final y = size.height - (values[i] - minValue) / range * size.height;
      i == 0 ? path.moveTo(0, y) : path.lineTo(i * step, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.values != values || old.color != color;
}
