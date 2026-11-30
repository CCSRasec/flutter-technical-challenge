import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/formatting/app_formatters.dart';
import '../../../../core/presentation/failure_message.dart';
import '../../../../core/result/result.dart';
import '../dashboard_view_model.dart';
import 'charts.dart';

/// Separada do saldo da conta: cotação de cripto não entra no saldo.
class CryptoWalletCard extends StatelessWidget {
  const CryptoWalletCard({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DashboardViewModel>();
    final state = context.select<DashboardViewModel, CryptoState>(
      (vm) => vm.crypto,
    );
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text('Carteira cripto', style: theme.textTheme.titleMedium),
            switch (state) {
              CryptoLoading() => const Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: CircularProgressIndicator()),
              ),
              CryptoUnavailable(failure: NotConfiguredFailure()) => const Text(
                'Cotações indisponíveis: chave da CoinGecko não configurada. '
                'O restante do app funciona normalmente.',
              ),
              CryptoUnavailable(:final failure) => Row(
                children: [
                  Expanded(child: Text(failureMessage(failure))),
                  TextButton(
                    onPressed: () => vm.loadCrypto(forceRefresh: true),
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
              CryptoLoaded() => _Wallet(
                state: state,
                chartCoinId: vm.chartCoinId,
                chartDays: vm.chartDays,
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _Wallet extends StatelessWidget {
  const _Wallet({
    required this.state,
    required this.chartCoinId,
    required this.chartDays,
  });

  final CryptoLoaded state;
  final String chartCoinId;
  final int chartDays;

  @override
  Widget build(BuildContext context) {
    final f = context.read<AppFormatters>();
    final theme = Theme.of(context);
    final wallet = state.wallet;
    final chartName = wallet.positions
        .where((p) => p.holding.coinId == chartCoinId)
        .map((p) => p.holding.name)
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          f.money(wallet.total),
          style: theme.textTheme.headlineSmall,
          semanticsLabel: 'Total da carteira cripto ${f.money(wallet.total)}',
        ),
        Text(
          state.refreshFailure == null
              ? 'Cotação de ${f.time(wallet.pricedAt)} (CoinGecko)'
              : 'Cotação de ${f.time(wallet.pricedAt)}, pode estar desatualizada.',
          style: theme.textTheme.bodySmall,
        ),
        for (final p in wallet.positions)
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${p.holding.name} (${p.holding.symbol})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(f.money(p.value)),
              ],
            ),
          ),
        if (state.history.length >= 2 && chartName != null) ...[
          Text(
            '$chartName nos últimos $chartDays dias',
            style: theme.textTheme.labelMedium,
          ),
          Sparkline(
            values: [for (final point in state.history) point.price.cents],
            color: theme.colorScheme.primary,
            semanticLabel:
                '$chartName de ${f.money(state.history.first.price)} '
                'para ${f.money(state.history.last.price)} em $chartDays dias',
          ),
        ],
      ],
    );
  }
}
