import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../../core/platform/device_security.dart';
import '../../../core/platform/local_authenticator.dart';
import '../../../core/preferences/user_preferences.dart';
import '../../../core/result/result.dart';
import '../../../core/time/local_calendar.dart';
import '../../crypto/domain/entities/crypto_wallet.dart';
import '../../crypto/domain/repositories/crypto_repository.dart';
import '../../transactions/domain/entities/transaction.dart';
import '../../transactions/domain/services/transaction_calculator.dart';
import '../../transactions/presentation/transactions_store.dart';

enum DashboardPeriod {
  week(days: 7, bucketDays: 1, label: '7 dias'),
  month(days: 30, bucketDays: 1, label: '30 dias'),
  quarter(days: 90, bucketDays: 7, label: '90 dias');

  const DashboardPeriod({
    required this.days,
    required this.bucketDays,
    required this.label,
  });

  final int days;

  /// Quantos dias cada barra do gráfico agrupa.
  final int bucketDays;
  final String label;
}

sealed class DashboardContent {
  const DashboardContent();
}

final class DashboardLoading extends DashboardContent {
  const DashboardLoading();
}

final class DashboardFailed extends DashboardContent {
  const DashboardFailed(this.failure);

  final Failure failure;
}

final class DashboardLoaded extends DashboardContent {
  DashboardLoaded({
    required this.balance,
    required this.summary,
    required List<BucketSummary> series,
    required List<Transaction> recent,
    required this.syncedAt,
    required this.isStale,
    required this.isRefreshing,
  }) : series = List.unmodifiable(series),
       recent = List.unmodifiable(recent);

  final Money balance;
  final PeriodSummary summary;
  final List<BucketSummary> series;
  final List<Transaction> recent;
  final DateTime syncedAt;
  final bool isStale;
  final bool isRefreshing;
}

sealed class CryptoState {
  const CryptoState();
}

final class CryptoLoading extends CryptoState {
  const CryptoLoading();
}

final class CryptoUnavailable extends CryptoState {
  const CryptoUnavailable(this.failure);

  final Failure failure;
}

final class CryptoLoaded extends CryptoState {
  CryptoLoaded({
    required this.wallet,
    required List<PricePoint> history,
    this.refreshFailure,
  }) : history = List.unmodifiable(history);

  final CryptoWallet wallet;

  /// Vazio se só o gráfico falhou: a carteira ainda aparece.
  final List<PricePoint> history;

  /// A última atualização falhou e a cotação mostrada é a anterior.
  final Failure? refreshFailure;
}

final class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this._store,
    required this._crypto,
    required this._preferences,
    required this._calendar,
    this._deviceSecurity,
    this._authenticator,
    DateTime Function()? now,
    this.recentCount = 5,
    this.chartCoinId = 'bitcoin',
    this.chartDays = 7,
  }) : _now = now ?? (() => DateTime.now().toUtc()) {
    _store.addListener(_onStoreChanged);
    _rebuildContent();
  }

  final TransactionsStore _store;
  final CryptoRepository _crypto;
  final UserPreferences _preferences;
  final LocalCalendar _calendar;
  final DeviceSecurity? _deviceSecurity;
  final LocalAuthenticator? _authenticator;
  final DateTime Function() _now;
  final int recentCount;
  final String chartCoinId;
  final int chartDays;

  DashboardContent _content = const DashboardLoading();
  DashboardContent get content => _content;

  DashboardPeriod _period = DashboardPeriod.month;
  DashboardPeriod get period => _period;

  bool _balanceHidden = false;
  bool get balanceHidden => _balanceHidden;

  /// O aparelho respondeu que não tem bloqueio de tela.
  bool _deviceLockMissing = false;
  bool get deviceLockMissing => _deviceLockMissing;

  CryptoState _cryptoState = const CryptoLoading();
  CryptoState get crypto => _cryptoState;

  int _cryptoRequest = 0;
  bool _disposed = false;

  Future<void> init() async {
    _balanceHidden = await _preferences.loadBalanceHidden();
    _deviceLockMissing = await _deviceSecurity?.isDeviceLockEnabled() == false;
    _notify();
    await loadCrypto();
  }

  void selectPeriod(DashboardPeriod period) {
    if (period == _period) return;
    _period = period;
    _rebuildContent();
    _notify();
  }

  /// Ocultar é livre; revelar pede biometria ou senha do aparelho.
  /// Devolve `false` quando o usuário não se autenticou.
  Future<bool> toggleBalanceVisibility() async {
    if (_balanceHidden && !await _confirmIdentity()) return false;
    _balanceHidden = !_balanceHidden;
    _notify();
    await _preferences.saveBalanceHidden(hidden: _balanceHidden);
    return true;
  }

  Future<bool> _confirmIdentity() async {
    final authenticator = _authenticator;
    if (authenticator == null) return true;
    final outcome = await authenticator.authenticate(
      reason: 'Confirme sua identidade para ver o saldo',
    );
    // Sem bloqueio configurado não há o que pedir; o dashboard já avisa.
    return outcome != AuthOutcome.denied;
  }

  Future<void> refresh() async {
    await Future.wait([_store.refresh(), loadCrypto(forceRefresh: true)]);
  }

  /// Respostas de uma chamada antiga são descartadas se outra começou depois.
  Future<void> loadCrypto({bool forceRefresh = false}) async {
    final request = ++_cryptoRequest;
    final previous = _cryptoState;
    if (previous is! CryptoLoaded) {
      _cryptoState = const CryptoLoading();
      _notify();
    }

    final (wallet, history) = await (
      _crypto.loadWallet(forceRefresh: forceRefresh),
      _crypto.loadPriceHistory(chartCoinId, days: chartDays),
    ).wait;
    if (request != _cryptoRequest) return;

    _cryptoState = switch ((wallet, previous)) {
      (Ok(:final value), _) => CryptoLoaded(
        wallet: value,
        history: switch (history) {
          Ok(:final value) => value,
          Err() => const [],
        },
      ),
      (Err(:final failure), CryptoLoaded(:final wallet, :final history)) =>
        CryptoLoaded(wallet: wallet, history: history, refreshFailure: failure),
      (Err(:final failure), _) => CryptoUnavailable(failure),
    };
    _notify();
  }

  void _onStoreChanged() {
    _rebuildContent();
    _notify();
  }

  void _rebuildContent() {
    _content = switch (_store.state) {
      TransactionsLoading() => const DashboardLoading(),
      TransactionsFailed(:final failure) => DashboardFailed(failure),
      TransactionsLoaded(:final snapshot, :final isRefreshing) => () {
        final now = _now();
        final today = _calendar.dayOf(now);
        final first = today.addDays(1 - _period.days);
        final transactions = snapshot.transactions;
        return DashboardLoaded(
          balance: TransactionCalculator.balance(transactions),
          summary: TransactionCalculator.summarize(
            transactions,
            _calendar.rangeOfDays(first, today),
          ),
          series: TransactionCalculator.series(
            transactions,
            _calendar,
            first: first,
            last: today,
            bucketDays: _period.bucketDays,
          ),
          recent: transactions.take(recentCount).toList(),
          syncedAt: snapshot.syncedAt,
          isStale: snapshot.isStale,
          isRefreshing: isRefreshing,
        );
      }(),
    };
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }
}
