import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../transactions/presentation/widgets/state_views.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import 'dashboard_view_model.dart';
import 'widgets/balance_card.dart';
import 'widgets/crypto_wallet_card.dart';
import 'widgets/period_summary_card.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DashboardViewModel>();
    final content = context.select<DashboardViewModel, DashboardContent>(
      (vm) => vm.content,
    );
    final now = context.read<DateTime Function()>()();
    final lockMissing = context.select<DashboardViewModel, bool>(
      (vm) => vm.deviceLockMissing,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Minha conta')),
      body: switch (content) {
        DashboardLoading() => const LoadingView(label: 'Carregando saldo'),
        DashboardFailed(:final failure) => FailureView(
          failure: failure,
          onRetry: vm.refresh,
        ),
        DashboardLoaded() => RefreshIndicator(
          onRefresh: vm.refresh,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (content.isStale)
                StaleBanner(syncedAt: content.syncedAt, now: now),
              if (lockMissing) const _DeviceLockWarning(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BalanceCard(balance: content.balance),
                    PeriodSummaryCard(content: content),
                    const CryptoWalletCard(),
                  ],
                ),
              ),
              _RecentHeader(
                onSeeAll: () =>
                    Navigator.of(context).pushNamed(AppRoutes.statement),
              ),
              if (content.recent.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Nenhuma transação ainda.'),
                )
              else
                for (final t in content.recent)
                  TransactionTile(
                    key: ValueKey(t.id),
                    transaction: t,
                    showDate: true,
                    onTap: () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.transactionDetails, arguments: t.id),
                  ),
            ],
          ),
        ),
      },
    );
  }
}

class _RecentHeader extends StatelessWidget {
  const _RecentHeader({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'Últimas transações',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        TextButton(onPressed: onSeeAll, child: const Text('Ver extrato')),
      ],
    ),
  );
}

class _DeviceLockWarning extends StatelessWidget {
  const _DeviceLockWarning();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.lock_open, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Seu aparelho está sem bloqueio de tela. Ative um código ou '
                'biometria para proteger seus dados.',
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
