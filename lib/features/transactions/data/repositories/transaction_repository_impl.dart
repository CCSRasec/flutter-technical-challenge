import '../../../../core/network/in_flight.dart';
import '../../../../core/network/remote_guard.dart';
import '../../../../core/network/retry_policy.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_snapshot.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/transaction_local_data_source.dart';
import '../datasources/transaction_remote_data_source.dart';
import '../dtos/transaction_dto.dart';
import '../mappers/transaction_mapper.dart';

/// Offline-first: sincroniza tudo, grava no cache e cai para ele quando o
/// servidor falha.
final class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl({
    required this._remote,
    required this._local,
    RetryPolicy? retry,
    DateTime Function()? now,
    this.pageSize = 50,
    this.maxPages = 100,
    this.maxCacheAge = const Duration(minutes: 5),
  }) : _retry = retry ?? RetryPolicy(),
       _now = now ?? (() => DateTime.now().toUtc());

  final TransactionRemoteDataSource _remote;
  final TransactionLocalDataSource _local;
  final RetryPolicy _retry;
  final DateTime Function() _now;
  final int pageSize;

  /// Proteção contra servidor que devolve cursor eternamente.
  final int maxPages;

  /// Até essa idade o cache é usado sem ir ao servidor.
  final Duration maxCacheAge;

  final _sync = InFlight<String, Result<TransactionSnapshot>>();

  @override
  Future<Result<TransactionSnapshot>> load({bool forceRefresh = false}) async {
    final cached = await _readCache();
    if (!forceRefresh &&
        cached != null &&
        _now().difference(cached.syncedAt) < maxCacheAge) {
      return Ok(cached);
    }

    final result = await _sync.run('sync', _syncRemote);
    return switch (result) {
      Err() when cached != null => Ok(cached.markStale()),
      _ => result,
    };
  }

  Future<TransactionSnapshot?> _readCache() async {
    try {
      final cache = await _local.read();
      if (cache == null) return null;
      return TransactionSnapshot(
        transactions: _toSortedEntities(cache.items),
        syncedAt: cache.syncedAt,
        isStale: false,
      );
    } on Exception {
      // Cache ilegível é o mesmo que não ter cache.
      return null;
    }
  }

  Future<Result<TransactionSnapshot>> _syncRemote() => guardRemote(() async {
    final items = await _fetchAllPages();
    final transactions = _toSortedEntities(items);
    final syncedAt = _now();
    await _writeCache(CachedTransactions(items: items, syncedAt: syncedAt));
    return TransactionSnapshot(
      transactions: transactions,
      syncedAt: syncedAt,
      isStale: false,
    );
  });

  Future<List<TransactionDto>> _fetchAllPages() async {
    final byId = <String, TransactionDto>{};
    String? cursor;

    for (var page = 0; page < maxPages; page++) {
      final requested = cursor;
      final dto = await _retry.run(
        () => _remote.fetchPage(cursor: requested, limit: pageSize),
      );
      for (final item in dto.items) {
        byId[item.id.trim()] = item;
      }

      cursor = dto.nextCursor;
      if (cursor == null) return byId.values.toList();
    }

    throw FormatException('Paginação não terminou após $maxPages páginas');
  }

  static List<Transaction> _toSortedEntities(List<TransactionDto> items) =>
      items.map(TransactionMapper.toEntity).toList()
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  Future<void> _writeCache(CachedTransactions cache) async {
    try {
      await _local.write(cache);
    } on Exception {
      // Sem cache o app continua certo; só perde o modo offline.
    }
  }
}
