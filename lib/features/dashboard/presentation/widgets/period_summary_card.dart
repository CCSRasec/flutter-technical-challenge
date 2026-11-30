import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatting/app_formatters.dart';
import '../dashboard_view_model.dart';
import 'charts.dart';

class PeriodSummaryCard extends StatelessWidget {
  const PeriodSummaryCard({super.key, required this.content});

  final DashboardLoaded content;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DashboardViewModel>();
    final period = context.select<DashboardViewModel, DashboardPeriod>(
      (vm) => vm.period,
    );
    final f = context.read<AppFormatters>();
    final colors = MoneyColors.of(context);
    final summary = content.summary;
    final series = content.series;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Resumo do período',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SegmentedButton<DashboardPeriod>(
              showSelectedIcon: false,
              segments: [
                for (final p in DashboardPeriod.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {period},
              onSelectionChanged: (s) => vm.selectPeriod(s.single),
            ),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _Total(
                  icon: Icons.south_west,
                  label: 'Entradas',
                  value: f.signedMoney(summary.income),
                  color: colors.income,
                ),
                _Total(
                  icon: Icons.north_east,
                  label: 'Saídas',
                  value: f.signedMoney(-summary.expense),
                  color: colors.expense,
                ),
                _Total(
                  icon: Icons.drag_handle,
                  label: 'Resultado',
                  value: f.money(summary.net),
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ],
            ),
            IncomeExpenseBarChart(
              income: [for (final b in series) b.summary.income.cents],
              expense: [for (final b in series) b.summary.expense.cents],
              incomeColor: colors.income,
              expenseColor: colors.expense,
              semanticLabel:
                  'Gráfico de ${series.length} barras dos últimos ${period.label}. '
                  'Entradas ${f.money(summary.income)}, '
                  'saídas ${f.money(summary.expense)}.',
            ),
            if (series.isNotEmpty)
              ExcludeSemantics(
                child: Column(
                  spacing: 4,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(f.shortDay(series.first.first)),
                        Text(f.shortDay(series.last.last)),
                      ],
                    ),
                    Wrap(
                      spacing: 12,
                      children: [
                        _Legend(color: colors.income, label: 'Entradas'),
                        _Legend(color: colors.expense, label: 'Saídas'),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 4),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              Text(
                value,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 10, height: 10, color: color),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}
