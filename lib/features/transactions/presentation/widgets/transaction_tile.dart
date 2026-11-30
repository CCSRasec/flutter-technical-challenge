import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatting/app_formatters.dart';
import '../../domain/entities/transaction.dart';
import 'transaction_labels.dart';

/// Entrada e saída se distinguem por ícone, sinal e texto, não só pela cor.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
    this.showDate = false,
  });

  final Transaction transaction;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final formatters = context.read<AppFormatters>();
    final theme = Theme.of(context);
    final t = transaction;
    final isIncome = t.type == TransactionType.income;
    final color = t.affectsBalance
        ? (isIncome
              ? MoneyColors.of(context).income
              : MoneyColors.of(context).expense)
        : theme.colorScheme.outline;
    final when = showDate
        ? formatters.dateTime(t.occurredAt)
        : formatters.time(t.occurredAt);
    final amount = formatters.signedMoney(t.signedAmount);

    return MergeSemantics(
      child: Semantics(
        button: true,
        label:
            '${t.type.label}, ${t.description}, $amount, ${t.status.label}, $when',
        excludeSemantics: true,
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            foregroundColor: color,
            child: Icon(isIncome ? Icons.south_west : Icons.north_east),
          ),
          title: Text(
            t.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            t.status == TransactionStatus.completed
                ? when
                : '$when · ${t.status.label}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.45,
            ),
            child: Text(
              amount,
              textAlign: TextAlign.end,
              style: theme.textTheme.titleSmall?.copyWith(
                color: color,
                decoration: switch (t.status) {
                  TransactionStatus.failed ||
                  TransactionStatus.reversed => TextDecoration.lineThrough,
                  _ => null,
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
