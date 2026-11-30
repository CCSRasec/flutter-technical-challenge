import 'package:flutter/foundation.dart';

import '../../../core/result/result.dart';
import '../domain/entities/transaction.dart';
import '../domain/entities/transaction_snapshot.dart';
import '../domain/repositories/transaction_repository.dart';

sealed class TransactionsState {
  const TransactionsState();
}

final class TransactionsLoading extends TransactionsState {
  const TransactionsLoading();
}

final class TransactionsFailed extends TransactionsState {
  const TransactionsFailed(this.failure);

  final Failure failure;
}

final class TransactionsLoaded extends TransactionsState {
  const TransactionsLoaded(this.snapshot, {this.isRefreshing = false});

  final TransactionSnapshot snapshot;
  final bool isRefreshing;
}

/// Fonte única de verdade da apresentação: dashboard, extrato e detalhes leem
/// o mesmo snapshot. Nenhuma tela guarda cópia própria das transações.
final class TransactionsStore extends ChangeNotifier {
  TransactionsStore(this._repository);

  final TransactionRepository _repository;

  TransactionsState _state = const TransactionsLoading();
  TransactionsState get state => _state;

  Future<void>? _pending;
  bool _disposed = false;

  /// Primeira carga: aceita cache recente.
  Future<void> load() => _pending ??= _fetch(forceRefresh: false);

  /// Pull-to-refresh e "tentar novamente": sempre vai ao servidor.
  Future<void> refresh() => _pending ??= _fetch(forceRefresh: true);

  Transaction? findById(String id) {
    if (_state case TransactionsLoaded(:final snapshot)) {
      for (final t in snapshot.transactions) {
        if (t.id == id) return t;
      }
    }
    return null;
  }

  Future<void> _fetch({required bool forceRefresh}) async {
    final previous = _state;
    _emit(switch (previous) {
      TransactionsLoaded(:final snapshot) => TransactionsLoaded(
        snapshot,
        isRefreshing: true,
      ),
      _ => const TransactionsLoading(),
    });

    try {
      final result = await _repository.load(forceRefresh: forceRefresh);
      _emit(switch ((result, previous)) {
        (Ok(:final value), _) => TransactionsLoaded(value),
        // Já havia dados na tela: mantém e sinaliza que estão velhos.
        (Err(), TransactionsLoaded(:final snapshot)) => TransactionsLoaded(
          snapshot.markStale(),
        ),
        (Err(:final failure), _) => TransactionsFailed(failure),
      });
    } finally {
      _pending = null;
    }
  }

  void _emit(TransactionsState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
