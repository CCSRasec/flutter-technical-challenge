import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/formatting/app_formatters.dart';
import '../../../../core/presentation/failure_message.dart';
import '../../../../core/result/result.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Carregando'});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(label: label, child: const CircularProgressIndicator()),
  );
}

class FailureView extends StatelessWidget {
  const FailureView({super.key, required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = failure is NoConnectionFailure;
    return _CenteredMessage(
      icon: offline ? Icons.wifi_off : Icons.error_outline,
      title: offline ? 'Você está offline' : 'Não foi possível carregar',
      message: failureMessage(failure),
      action: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Tentar novamente'),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => _CenteredMessage(
    icon: Icons.receipt_long_outlined,
    title: title,
    message: message,
    action: action,
  );
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
            if (action case final action?) ...[
              const SizedBox(height: 16),
              action,
            ],
          ],
        ),
      ),
    );
  }
}

/// "Dados de HH:mm, podem estar desatualizados."
class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.syncedAt, required this.now});

  final DateTime syncedAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final formatters = context.read<AppFormatters>();
    final calendar = formatters.calendar;
    final sameDay = calendar.dayOf(syncedAt) == calendar.dayOf(now);
    final when = sameDay
        ? formatters.time(syncedAt)
        : formatters.dateTime(syncedAt);
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: scheme.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.cloud_off, color: scheme.onTertiaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Dados de $when, podem estar desatualizados.',
                  style: TextStyle(color: scheme.onTertiaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
