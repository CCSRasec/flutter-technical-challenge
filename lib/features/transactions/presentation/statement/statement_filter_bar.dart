import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/formatting/app_formatters.dart';
import '../../../../core/time/calendar_day.dart';
import '../../domain/entities/period_choice.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/services/transaction_filter.dart';
import '../widgets/transaction_labels.dart';
import 'statement_view_model.dart';

class StatementFilterBar extends StatelessWidget {
  const StatementFilterBar({super.key, required this.searchController});

  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<StatementViewModel>();
    final filters = context.select<StatementViewModel, StatementFilters>(
      (vm) => vm.filters,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: searchController,
            onChanged: vm.onSearchChanged,
            maxLength: TransactionFilter.maxQueryLength,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Buscar por descrição',
              prefixIcon: const Icon(Icons.search),
              counterText: '',
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: filters.isActive || searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpar filtros',
                      icon: const Icon(Icons.filter_alt_off),
                      onPressed: () {
                        searchController.clear();
                        vm.clearFilters();
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final (type, label) in const [
                  (null, 'Todas'),
                  (TransactionType.income, 'Entradas'),
                  (TransactionType.expense, 'Saídas'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: filters.type == type,
                    onSelected: (_) => vm.setType(type),
                  ),
                const _Divider(),
                for (final status in TransactionStatus.values)
                  FilterChip(
                    label: Text(status.label),
                    selected: filters.statuses.contains(status),
                    onSelected: (_) => vm.toggleStatus(status),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final (period, label) in const [
                  (AllTime(), 'Todo o período'),
                  (LastDays(7), '7 dias'),
                  (LastDays(30), '30 dias'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: filters.period == period,
                    onSelected: (_) => vm.setPeriod(period),
                  ),
                ChoiceChip(
                  avatar: const Icon(Icons.date_range, size: 18),
                  label: Text(switch (filters.period) {
                    CustomDays(:final first, :final last) =>
                      '${_short(context, first)} a ${_short(context, last)}',
                    _ => 'Personalizado',
                  }),
                  selected: filters.period is CustomDays,
                  onSelected: (_) => _pickRange(context, vm, filters.period),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _short(BuildContext context, CalendarDay day) =>
      context.read<AppFormatters>().shortDay(day);

  Future<void> _pickRange(
    BuildContext context,
    StatementViewModel vm,
    PeriodChoice current,
  ) async {
    final calendar = context.read<AppFormatters>().calendar;
    final today = calendar.dayOf(context.read<DateTime Function()>()());
    DateTime asDate(CalendarDay d) => DateTime(d.year, d.month, d.day);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: asDate(today.addDays(-365 * 5)),
      lastDate: asDate(today),
      initialDateRange: switch (current) {
        CustomDays(:final first, :final last) => DateTimeRange(
          start: asDate(first),
          end: asDate(last),
        ),
        _ => null,
      },
      helpText: 'Selecione o período',
    );
    if (picked == null) return;
    vm.setPeriod(
      CustomDays(
        CalendarDay(picked.start.year, picked.start.month, picked.start.day),
        CalendarDay(picked.end.year, picked.end.month, picked.end.day),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 24, child: VerticalDivider(width: 8));
}
