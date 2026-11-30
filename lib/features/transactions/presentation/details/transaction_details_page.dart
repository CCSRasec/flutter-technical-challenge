import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatting/app_formatters.dart';
import '../../domain/entities/transaction.dart';
import '../transactions_store.dart';
import '../widgets/state_views.dart';
import '../widgets/transaction_labels.dart';

class TransactionDetailsPage extends StatelessWidget {
  const TransactionDetailsPage({super.key, required this.transactionId});

  final String transactionId;

  @override
  Widget build(BuildContext context) {
    // Lê da mesma fonte que o extrato: valor e status batem por construção.
    final transaction = context.select<TransactionsStore, Transaction?>(
      (store) => store.findById(transactionId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes')),
      body: transaction == null
          ? const EmptyView(
              title: 'Transação não encontrada',
              message: 'Ela pode ter sido removida na última sincronização.',
            )
          : _Details(transaction: transaction),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final formatters = context.read<AppFormatters>();
    final theme = Theme.of(context);
    final t = transaction;
    final isIncome = t.type == TransactionType.income;
    final amount = formatters.signedMoney(t.signedAmount);
    final color = t.affectsBalance
        ? (isIncome
              ? MoneyColors.of(context).income
              : MoneyColors.of(context).expense)
        : theme.colorScheme.outline;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Semantics(
          label: '${t.type.label} de $amount',
          excludeSemantics: true,
          child: Column(
            children: [
              Icon(
                isIncome ? Icons.south_west : Icons.north_east,
                color: color,
                size: 40,
              ),
              const SizedBox(height: 8),
              Text(
                amount,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(color: color),
              ),
              Text(t.type.label, style: theme.textTheme.labelLarge),
            ],
          ),
        ),
        if (!t.affectsBalance) ...[
          const SizedBox(height: 12),
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Esta transação não entra no saldo: só transações concluídas contam.',
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _Field(label: 'Descrição', value: t.description),
        _Field(label: 'Status', value: t.status.label),
        _Field(label: 'Data e hora', value: formatters.dateTime(t.occurredAt)),
        _Field(
          label: 'Identificador',
          value: t.id,
          trailing: IconButton(
            tooltip: 'Copiar identificador',
            icon: const Icon(Icons.copy),
            onPressed: () => _copyId(context, t.id),
          ),
        ),
        for (final MapEntry(:key, :value) in t.metadata.entries)
          _Field(label: _metadataLabel(key), value: _metadataValue(value)),
      ],
    );
  }

  Future<void> _copyId(BuildContext context, String id) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Identificador copiado')));
  }

  static String _metadataLabel(String key) => switch (key) {
    'channel' => 'Canal',
    _ => key,
  };

  static String _metadataValue(String value) => switch (value) {
    'pix' => 'Pix',
    'cartao' => 'Cartão',
    'boleto' => 'Boleto',
    'ted' => 'TED',
    _ => value,
  };
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value, this.trailing});

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: Theme.of(context).textTheme.labelMedium),
    subtitle: SelectableText(
      value,
      style: Theme.of(context).textTheme.bodyLarge,
    ),
    trailing: trailing,
  );
}
