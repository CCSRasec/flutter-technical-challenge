import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result/result.dart';
import '../../../../core/time/local_calendar.dart';
import '../../domain/entities/period_choice.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/services/transaction_filter.dart';
import '../../domain/services/transaction_grouper.dart';
import '../transactions_store.dart';

/// O que o usuário escolheu na tela, antes de virar [TransactionFilter].
final class StatementFilters {
  const StatementFilters({
    this.type,
    this.statuses = const {},
    this.period = const AllTime(),
    this.query = '',
  });

  final TransactionType? type;
  final Set<TransactionStatus> statuses;
  final PeriodChoice period;
  final String query;

  bool get isActive =>
      type != null ||
      statuses.isNotEmpty ||
      period != const AllTime() ||
      query.trim().isNotEmpty;

  StatementFilters copyWith({
    TransactionType? Function()? type,
    Set<TransactionStatus>? statuses,
    PeriodChoice? period,
    String? query,
  }) => StatementFilters(
    type: type != null ? type() : this.type,
    statuses: statuses ?? this.statuses,
    period: period ?? this.period,
    query: query ?? this.query,
  );

  @override
  bool operator ==(Object other) =>
      other is StatementFilters &&
      other.type == type &&
      setEquals(other.statuses, statuses) &&
      other.period == period &&
      other.query == query;

  @override
  int get hashCode =>
      Object.hash(type, Object.hashAllUnordered(statuses), period, query);
}

sealed class StatementState {
  const StatementState();
}

final class StatementLoading extends StatementState {
  const StatementLoading();
}

final class StatementFailed extends StatementState {
  const StatementFailed(this.failure);

  final Failure failure;
}

final class StatementLoaded extends StatementState {
  StatementLoaded({
    required List<DayGroup> groups,
    required this.visibleCount,
    required this.totalMatches,
    required this.syncedAt,
    required this.isStale,
    required this.isRefreshing,
  }) : groups = List.unmodifiable(groups);

  final List<DayGroup> groups;
  final int visibleCount;
  final int totalMatches;
  final DateTime syncedAt;
  final bool isStale;
  final bool isRefreshing;

  bool get hasMore => visibleCount < totalMatches;
  bool get isEmpty => totalMatches == 0;
}

/// Vive acima das rotas: filtros, busca e posição sobrevivem a ir para os
/// detalhes, voltar ao dashboard e abrir o extrato de novo.
final class StatementViewModel extends ChangeNotifier {
  StatementViewModel({
    required this._store,
    required this._calendar,
    DateTime Function()? now,
    this.pageSize = 20,
    this.debounce = const Duration(milliseconds: 400),
  }) : _now = now ?? (() => DateTime.now().toUtc()) {
    _visibleCount = pageSize;
    _store.addListener(_onStoreChanged);
    _refilter();
  }

  final TransactionsStore _store;
  final LocalCalendar _calendar;
  final DateTime Function() _now;
  final int pageSize;
  final Duration debounce;

  StatementFilters _filters = const StatementFilters();
  StatementFilters get filters => _filters;

  /// O texto digitado; só vira filtro depois do [debounce].
  String _searchText = '';
  String get searchText => _searchText;

  StatementState _state = const StatementLoading();
  StatementState get state => _state;

  /// A tela devolve aqui o deslocamento ao sair e lê ao voltar.
  double scrollOffset = 0;

  late int _visibleCount;
  List<Transaction> _matches = const [];
  Timer? _debounceTimer;

  void onSearchChanged(String text) {
    _searchText = text;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () {
      _apply(_filters.copyWith(query: text));
    });
  }

  void setType(TransactionType? type) =>
      _apply(_filters.copyWith(type: () => type));

  void toggleStatus(TransactionStatus status) {
    final statuses = {..._filters.statuses};
    if (!statuses.remove(status)) statuses.add(status);
    _apply(_filters.copyWith(statuses: statuses));
  }

  void setPeriod(PeriodChoice period) =>
      _apply(_filters.copyWith(period: period));

  void clearFilters() {
    _debounceTimer?.cancel();
    _searchText = '';
    _apply(const StatementFilters());
  }

  /// Scroll infinito: revela a próxima página do que já foi filtrado.
  void loadMore() {
    if (_state case StatementLoaded(hasMore: true)) {
      _visibleCount += pageSize;
      _publish();
    }
  }

  Future<void> refresh() => _store.refresh();

  void _apply(StatementFilters filters) {
    if (filters == _filters) return;
    _filters = filters;
    _visibleCount = pageSize;
    scrollOffset = 0;
    _refilter();
    notifyListeners();
  }

  void _onStoreChanged() {
    _refilter();
    notifyListeners();
  }

  void _refilter() {
    if (_store.state case TransactionsLoaded(:final snapshot)) {
      final filter = TransactionFilter(
        type: _filters.type,
        statuses: _filters.statuses,
        period: _filters.period.resolve(_calendar, _now()),
        query: _filters.query,
      );
      _matches = filter.apply(snapshot.transactions);
    } else {
      _matches = const [];
    }
    _rebuildState();
  }

  void _publish() {
    _rebuildState();
    notifyListeners();
  }

  void _rebuildState() {
    _state = switch (_store.state) {
      TransactionsLoading() => const StatementLoading(),
      TransactionsFailed(:final failure) => StatementFailed(failure),
      TransactionsLoaded(:final snapshot, :final isRefreshing) =>
        StatementLoaded(
          groups: TransactionGrouper.byDay(
            _matches.take(_visibleCount),
            _calendar,
          ),
          visibleCount: _visibleCount.clamp(0, _matches.length),
          totalMatches: _matches.length,
          syncedAt: snapshot.syncedAt,
          isStale: snapshot.isStale,
          isRefreshing: isRefreshing,
        ),
    };
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }
}
