import 'dart:async';

import 'package:extrato_financeiro/core/platform/device_security.dart';
import 'package:extrato_financeiro/core/platform/local_authenticator.dart';
import 'package:extrato_financeiro/core/preferences/user_preferences.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/core/security/cache_cipher.dart';
import 'package:extrato_financeiro/core/time/local_calendar.dart';
import 'package:extrato_financeiro/features/crypto/domain/entities/crypto_wallet.dart';
import 'package:extrato_financeiro/features/crypto/domain/repositories/crypto_repository.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction_snapshot.dart';
import 'package:extrato_financeiro/features/transactions/domain/repositories/transaction_repository.dart';

final agora = DateTime.utc(2026, 11, 28, 15);

const saoPaulo = FixedOffsetCalendar(Duration(hours: -3));

TransactionSnapshot snapshotDe(
  List<Transaction> transactions, {
  bool isStale = false,
  DateTime? syncedAt,
}) => TransactionSnapshot(
  transactions: transactions,
  syncedAt: syncedAt ?? agora,
  isStale: isStale,
);

/// Cada chamada consome a próxima resposta. Um [Completer] segura a resposta
/// até o teste liberar.
final class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository([List<Object>? responses])
    : responses = responses ?? [];

  final List<Object> responses;
  final forceRefreshCalls = <bool>[];

  @override
  Future<Result<TransactionSnapshot>> load({bool forceRefresh = false}) async {
    forceRefreshCalls.add(forceRefresh);
    final next = responses.length == 1
        ? responses.first
        : responses.removeAt(0);
    return switch (next) {
      final Completer<Result<TransactionSnapshot>> c => c.future,
      final TransactionSnapshot s => Ok(s),
      final Failure f => Err(f),
      _ => throw StateError('Resposta inválida: $next'),
    };
  }
}

final class FakeCryptoRepository implements CryptoRepository {
  FakeCryptoRepository({List<Object>? wallet, Object? history})
    : walletResponses = wallet ?? [const NotConfiguredFailure()],
      historyResponse = history ?? const NotConfiguredFailure();

  final List<Object> walletResponses;
  Object historyResponse;
  final forceRefreshCalls = <bool>[];

  @override
  Future<Result<CryptoWallet>> loadWallet({bool forceRefresh = false}) async {
    forceRefreshCalls.add(forceRefresh);
    final next = walletResponses.length == 1
        ? walletResponses.first
        : walletResponses.removeAt(0);
    return switch (next) {
      final Completer<Result<CryptoWallet>> c => c.future,
      final CryptoWallet w => Ok(w),
      final Failure f => Err(f),
      _ => throw StateError('Resposta inválida: $next'),
    };
  }

  @override
  Future<Result<List<PricePoint>>> loadPriceHistory(
    String coinId, {
    required int days,
  }) async => switch (historyResponse) {
    final List<PricePoint> points => Ok(points),
    final Failure f => Err(f),
    _ => throw StateError('Resposta inválida'),
  };
}

final class MemoryPreferences implements UserPreferences {
  MemoryPreferences({this.balanceHidden = false});

  bool balanceHidden;

  @override
  Future<bool> loadBalanceHidden() async => balanceHidden;

  @override
  Future<void> saveBalanceHidden({required bool hidden}) async {
    balanceHidden = hidden;
  }
}

final class MemoryKeyStore implements KeyStore {
  MemoryKeyStore([Map<String, String>? values]) : values = {...?values};

  final Map<String, String> values;
  int writes = 0;
  bool failNextRead = false;

  @override
  Future<String?> read(String name) async {
    if (failNextRead) {
      failNextRead = false;
      throw Exception('keystore indisponível');
    }
    return values[name];
  }

  @override
  Future<void> write(String name, String value) async {
    writes++;
    values[name] = value;
  }
}

final class FakeAuthenticator implements LocalAuthenticator {
  FakeAuthenticator([this.outcome = AuthOutcome.authenticated]);

  AuthOutcome outcome;
  int calls = 0;

  @override
  Future<AuthOutcome> authenticate({required String reason}) async {
    calls++;
    return outcome;
  }
}

final class FakeDeviceSecurity implements DeviceSecurity {
  const FakeDeviceSecurity(this.answer);

  final bool? answer;

  @override
  Future<bool?> isDeviceLockEnabled() async => answer;
}
