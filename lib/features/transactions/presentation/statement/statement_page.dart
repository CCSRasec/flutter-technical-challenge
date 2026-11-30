import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/routes.dart';
import '../../../../core/formatting/app_formatters.dart';
import '../../../../core/time/calendar_day.dart';
import '../../domain/entities/transaction.dart';
import '../widgets/state_views.dart';
import '../widgets/transaction_tile.dart';
import 'statement_filter_bar.dart';
import 'statement_view_model.dart';

class StatementPage extends StatefulWidget {
  const StatementPage({super.key});

  @override
  State<StatementPage> createState() => _StatementPageState();
}

class _StatementPageState extends State<StatementPage> {
  late final StatementViewModel _viewModel;
  late final ScrollController _scroll;
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<StatementViewModel>();
    _scroll = ScrollController(initialScrollOffset: _viewModel.scrollOffset);
    _search = TextEditingController(text: _viewModel.searchText);
  }

  @override
  void dispose() {
    if (_scroll.hasClients) _viewModel.scrollOffset = _scroll.offset;
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.select<StatementViewModel, StatementState>(
      (vm) => vm.state,
    );
    final now = context.read<DateTime Function()>()();

    return Scaffold(
      appBar: AppBar(title: const Text('Extrato')),
      body: Column(
        children: [
          StatementFilterBar(searchController: _search),
          if (state case StatementLoaded(isStale: true, :final syncedAt))
            StaleBanner(syncedAt: syncedAt, now: now),
          Expanded(
            child: switch (state) {
              StatementLoading() => const LoadingView(
                label: 'Carregando extrato',
              ),
              StatementFailed(:final failure) => FailureView(
                failure: failure,
                onRetry: _viewModel.refresh,
              ),
              StatementLoaded() => RefreshIndicator(
                onRefresh: _viewModel.refresh,
                child: state.isEmpty
                    ? _EmptyStatement(viewModel: _viewModel)
                    : _StatementList(
                        state: state,
                        controller: _scroll,
                        now: now,
                        onLoadMore: _viewModel.loadMore,
                      ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyStatement extends StatelessWidget {
  const _EmptyStatement({required this.viewModel});

  final StatementViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final filtered = viewModel.filters.isActive;
    // ListView para o pull-to-refresh funcionar mesmo sem itens.
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: constraints.maxHeight,
            child: EmptyView(
              title: filtered
                  ? 'Nenhuma transação encontrada'
                  : 'Nenhuma transação ainda',
              message: filtered
                  ? 'Tente outros filtros ou outra busca.'
                  : 'Quando houver movimentações, elas aparecem aqui.',
              action: filtered
                  ? OutlinedButton(
                      onPressed: viewModel.clearFilters,
                      child: const Text('Limpar filtros'),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

sealed class _Row {
  const _Row();
}

final class _HeaderRow extends _Row {
  const _HeaderRow(this.day);
  final CalendarDay day;
}

final class _TransactionRow extends _Row {
  const _TransactionRow(this.transaction);
  final Transaction transaction;
}

final class _LoadMoreRow extends _Row {
  const _LoadMoreRow();
}

class _StatementList extends StatelessWidget {
  const _StatementList({
    required this.state,
    required this.controller,
    required this.now,
    required this.onLoadMore,
  });

  final StatementLoaded state;
  final ScrollController controller;
  final DateTime now;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final rows = <_Row>[
      for (final group in state.groups) ...[
        _HeaderRow(group.day),
        for (final t in group.transactions) _TransactionRow(t),
      ],
      if (state.hasMore) const _LoadMoreRow(),
    ];
    final formatters = context.read<AppFormatters>();

    return ListView.builder(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: rows.length,
      itemBuilder: (context, index) => switch (rows[index]) {
        _HeaderRow(:final day) => _DayHeader(
          key: ValueKey(day),
          label: formatters.dayHeader(day, now: now),
        ),
        _TransactionRow(:final transaction) => TransactionTile(
          key: ValueKey(transaction.id),
          transaction: transaction,
          onTap: () => Navigator.of(
            context,
          ).pushNamed(AppRoutes.transactionDetails, arguments: transaction.id),
        ),
        _LoadMoreRow() => _LoadMoreTrigger(
          key: ValueKey('more-${state.visibleCount}'),
          onVisible: onLoadMore,
        ),
      },
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(label, style: Theme.of(context).textTheme.labelLarge),
    ),
  );
}

/// O builder só cria este item quando ele chega perto da tela: é o sinal
/// para revelar a próxima página.
class _LoadMoreTrigger extends StatefulWidget {
  const _LoadMoreTrigger({super.key, required this.onVisible});

  final VoidCallback onVisible;

  @override
  State<_LoadMoreTrigger> createState() => _LoadMoreTriggerState();
}

class _LoadMoreTriggerState extends State<_LoadMoreTrigger> {
  @override
  void initState() {
    super.initState();
    // Não dá para notificar durante o build da lista.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onVisible();
    });
  }

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(16),
    child: Center(child: CircularProgressIndicator()),
  );
}
