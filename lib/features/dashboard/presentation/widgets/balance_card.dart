import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/formatting/app_formatters.dart';
import '../../../../core/money/money.dart';
import '../dashboard_view_model.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.balance});

  final Money balance;

  @override
  Widget build(BuildContext context) {
    final hidden = context.select<DashboardViewModel, bool>(
      (vm) => vm.balanceHidden,
    );
    final formatted = context.read<AppFormatters>().money(balance);
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                label: hidden
                    ? 'Saldo disponível oculto'
                    : 'Saldo disponível $formatted',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saldo disponível', style: theme.textTheme.labelLarge),
                    const SizedBox(height: 4),
                    Text(
                      hidden ? 'R\$ ••••••' : formatted,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: hidden ? 'Mostrar saldo' : 'Ocultar saldo',
              icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
              onPressed: () => _toggle(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final changed = await context
        .read<DashboardViewModel>()
        .toggleBalanceVisibility();
    if (!changed) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Saldo mantido oculto.')));
    }
  }
}
