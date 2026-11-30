import 'dart:async';

import 'package:extrato_financeiro/core/network/network_exception.dart';
import 'package:extrato_financeiro/core/network/retry_policy.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:extrato_financeiro/features/transactions/data/datasources/transaction_remote_data_source.dart';
import 'package:extrato_financeiro/features/transactions/data/dtos/transaction_dto.dart';
import 'package:extrato_financeiro/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:extrato_financeiro/features/transactions/domain/entities/transaction_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

/// Datasource falso: cada chamada consome a próxima resposta da fila.
final class FakeRemote implements TransactionRemoteDataSource {
  FakeRemote(this.responses);

  final List<Object> responses;
  final cursorsRecebidos = <String?>[];

  @override
  Future<TransactionPageDto> fetchPage({
    String? cursor,
    required int limit,
  }) async {
    cursorsRecebidos.add(cursor);
    final next = responses.removeAt(0);
    if (next is Completer<TransactionPageDto>) return next.future;
    if (next is TransactionPageDto) return next;
    if (next is Exception) throw next;
    throw StateError('Resposta de teste inválida: $next');
  }
}

final class MemoryLocal implements TransactionLocalDataSource {
  MemoryLocal([this.stored]);

  CachedTransactions? stored;
  bool failOnWrite = false;

  @override
  Future<CachedTransactions?> read() async => stored;

  @override
  Future<void> write(CachedTransactions cache) async {
    if (failOnWrite) throw Exception('disco cheio');
    stored = cache;
  }
}

TransactionDto item(String id, {String createdAt = '2026-11-20T12:00:00Z'}) =>
    TransactionDto(
      id: id,
      description: 'Compra',
      amount: 1000,
      direction: 'debit',
      status: 'settled',
      createdAt: createdAt,
      metadata: const {},
    );

TransactionPageDto page(List<TransactionDto> items, [String? next]) =>
    TransactionPageDto(items: items, nextCursor: next);

final _agora = DateTime.utc(2026, 11, 28, 15);

final esperas = <Duration>[];

TransactionRepositoryImpl repo(
  FakeRemote remote, {
  int maxPages = 100,
  MemoryLocal? local,
  DateTime Function()? now,
}) => TransactionRepositoryImpl(
  remote: remote,
  local: local ?? MemoryLocal(),
  now: now ?? () => _agora,
  maxPages: maxPages,
  retry: RetryPolicy(maxAttempts: 1, sleep: (d) async => esperas.add(d)),
);

CachedTransactions cacheDe(List<String> ids, DateTime syncedAt) =>
    CachedTransactions(
      items: [for (final id in ids) item(id)],
      syncedAt: syncedAt,
    );

TransactionSnapshot ok(Result<TransactionSnapshot> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => fail('Esperava Ok, veio $failure'),
};

Failure err(Result<TransactionSnapshot> result) => switch (result) {
  Ok() => fail('Esperava Err, veio Ok'),
  Err(:final failure) => failure,
};

void main() {
  test('junta todas as páginas seguindo o cursor', () async {
    final remote = FakeRemote([
      page([item('a'), item('b')], 'c1'),
      page([item('c')], 'c2'),
      page([item('d')]),
    ]);

    final snapshot = ok(await repo(remote).load());

    expect(snapshot.transactions.map((t) => t.id).toSet(), {
      'a',
      'b',
      'c',
      'd',
    });
    expect(remote.cursorsRecebidos, [null, 'c1', 'c2']);
  });

  test('transação repetida entre páginas aparece uma vez só', () async {
    final remote = FakeRemote([
      page([item('a'), item('b')], 'c1'),
      page([item('b'), item('c')]),
    ]);

    final snapshot = ok(await repo(remote).load());

    expect(snapshot.transactions, hasLength(3));
  });

  test('ordena da mais recente para a mais antiga', () async {
    final remote = FakeRemote([
      page([
        item('velha', createdAt: '2026-11-01T10:00:00Z'),
        item('nova', createdAt: '2026-11-25T10:00:00Z'),
        item('meio', createdAt: '2026-11-10T10:00:00Z'),
      ]),
    ]);

    final snapshot = ok(await repo(remote).load());

    expect(snapshot.transactions.map((t) => t.id), ['nova', 'meio', 'velha']);
  });

  test('marca o instante da sincronização e não está desatualizado', () async {
    final snapshot = ok(
      await repo(
        FakeRemote([
          page([item('a')]),
        ]),
      ).load(),
    );

    expect(snapshot.syncedAt, _agora);
    expect(snapshot.isStale, isFalse);
  });

  test('servidor sem transações devolve lista vazia, não erro', () async {
    final snapshot = ok(await repo(FakeRemote([page([])])).load());

    expect(snapshot.transactions, isEmpty);
  });

  group('converte erros em falhas', () {
    Future<Failure> falhaPara(Object erro) async =>
        err(await repo(FakeRemote([erro])).load());

    test('sem conexão', () async {
      expect(
        await falhaPara(const NoConnectionException()),
        isA<NoConnectionFailure>(),
      );
    });

    test('limite de requisições preserva o Retry-After', () async {
      expect(
        await falhaPara(
          const RateLimitException(retryAfter: Duration(seconds: 5)),
        ),
        isA<RateLimitFailure>().having(
          (f) => f.retryAfter,
          'retryAfter',
          const Duration(seconds: 5),
        ),
      );
    });

    test('status HTTP preserva o código', () async {
      expect(
        await falhaPara(const HttpStatusException(503)),
        isA<ServerFailure>().having((f) => f.statusCode, 'status', 503),
      );
    });

    test('resposta malformada vira dado inválido', () async {
      expect(
        await falhaPara(const FormatException('quebrado')),
        isA<InvalidDataFailure>(),
      );
    });

    test('exceção desconhecida vira falha inesperada', () async {
      expect(await falhaPara(Exception('???')), isA<UnexpectedFailure>());
    });
  });

  test('item que o mapper rejeita vira dado inválido', () async {
    const invalido = TransactionDto(
      id: 'x',
      description: 'Compra',
      amount: -1,
      direction: 'debit',
      status: 'settled',
      createdAt: '2026-11-20T12:00:00Z',
      metadata: {},
    );

    final failure = err(
      await repo(
        FakeRemote([
          page([item('a'), invalido]),
        ]),
      ).load(),
    );

    expect(failure, isA<InvalidDataFailure>());
  });

  test('falha na segunda página descarta o que veio na primeira', () async {
    final failure = err(
      await repo(
        FakeRemote([
          page([item('a')], 'c1'),
          const NoConnectionException(),
        ]),
      ).load(),
    );

    expect(failure, isA<NoConnectionFailure>());
  });

  test('para de paginar no limite de páginas', () async {
    final remote = FakeRemote([
      page([item('a')], 'c1'),
      page([item('b')], 'c1'),
      page([item('c')], 'c1'),
    ]);

    final failure = err(await repo(remote, maxPages: 2).load());

    expect(failure, isA<InvalidDataFailure>());
    expect(remote.cursorsRecebidos, hasLength(2));
  });

  group('cache local', () {
    test('sincronização bem-sucedida grava o cache com o instante', () async {
      final local = MemoryLocal();

      await repo(
        FakeRemote([
          page([item('a')]),
        ]),
        local: local,
      ).load();

      expect(local.stored!.items.map((i) => i.id), ['a']);
      expect(local.stored!.syncedAt, _agora);
    });

    test('cache recente é usado sem ir ao servidor', () async {
      final remote = FakeRemote([]);
      final local = MemoryLocal(
        cacheDe(['a'], _agora.subtract(const Duration(minutes: 4))),
      );

      final snapshot = ok(await repo(remote, local: local).load());

      expect(snapshot.transactions.map((t) => t.id), ['a']);
      expect(snapshot.isStale, isFalse);
      expect(remote.cursorsRecebidos, isEmpty);
    });

    test('cache com exatamente a idade máxima já vai ao servidor', () async {
      final remote = FakeRemote([
        page([item('novo')]),
      ]);
      final local = MemoryLocal(
        cacheDe(['velho'], _agora.subtract(const Duration(minutes: 5))),
      );

      final snapshot = ok(await repo(remote, local: local).load());

      expect(snapshot.transactions.map((t) => t.id), ['novo']);
    });

    test('forceRefresh ignora cache recente', () async {
      final remote = FakeRemote([
        page([item('novo')]),
      ]);
      final local = MemoryLocal(cacheDe(['velho'], _agora));

      final snapshot = ok(
        await repo(remote, local: local).load(forceRefresh: true),
      );

      expect(snapshot.transactions.map((t) => t.id), ['novo']);
    });

    test('servidor falhou e há cache: devolve o cache desatualizado', () async {
      final sincronizadoEm = _agora.subtract(const Duration(hours: 3));
      final local = MemoryLocal(cacheDe(['a', 'b'], sincronizadoEm));

      final snapshot = ok(
        await repo(
          FakeRemote([const NoConnectionException()]),
          local: local,
        ).load(forceRefresh: true),
      );

      expect(snapshot.isStale, isTrue);
      expect(snapshot.syncedAt, sincronizadoEm);
      expect(snapshot.transactions, hasLength(2));
    });

    test('servidor falhou e não há cache: devolve a falha', () async {
      final failure = err(
        await repo(FakeRemote([const NoConnectionException()])).load(),
      );

      expect(failure, isA<NoConnectionFailure>());
    });

    test('dado inválido do servidor não sobrescreve o cache bom', () async {
      final local = MemoryLocal(cacheDe(['bom'], _agora));
      const invalido = TransactionDto(
        id: 'x',
        description: 'Compra',
        amount: 1,
        direction: 'sideways',
        status: 'settled',
        createdAt: '2026-11-20T12:00:00Z',
        metadata: {},
      );

      final snapshot = ok(
        await repo(
          FakeRemote([
            page([invalido]),
          ]),
          local: local,
        ).load(forceRefresh: true),
      );

      expect(snapshot.isStale, isTrue);
      expect(local.stored!.items.map((i) => i.id), ['bom']);
    });

    test('falha ao gravar o cache não derruba a sincronização', () async {
      final local = MemoryLocal()..failOnWrite = true;

      final snapshot = ok(
        await repo(
          FakeRemote([
            page([item('a')]),
          ]),
          local: local,
        ).load(),
      );

      expect(snapshot.transactions, hasLength(1));
    });
  });

  test('chamadas simultâneas compartilham uma única sincronização', () async {
    final resposta = Completer<TransactionPageDto>();
    final remote = FakeRemote([resposta]);
    final repositorio = repo(remote);

    final primeira = repositorio.load();
    final segunda = repositorio.load(forceRefresh: true);
    await Future<void>.delayed(Duration.zero);
    resposta.complete(page([item('a')]));

    expect(ok(await primeira).transactions, hasLength(1));
    expect(ok(await segunda).transactions, hasLength(1));
    expect(remote.cursorsRecebidos, hasLength(1));
  });

  test('repete a página que levou 429 e continua do mesmo cursor', () async {
    final remote = FakeRemote([
      page([item('a')], 'c1'),
      const RateLimitException(retryAfter: Duration(seconds: 1)),
      page([item('b')]),
    ]);
    final repositorio = TransactionRepositoryImpl(
      remote: remote,
      local: MemoryLocal(),
      now: () => _agora,
      retry: RetryPolicy(sleep: (_) async {}),
    );

    final snapshot = ok(await repositorio.load());

    expect(snapshot.transactions, hasLength(2));
    expect(remote.cursorsRecebidos, [null, 'c1', 'c1']);
  });
}
