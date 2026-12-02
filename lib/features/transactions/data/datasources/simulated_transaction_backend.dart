import 'dart:convert';
import 'dart:math';

import '../../../../core/network/network_exception.dart';
import '../dtos/transaction_dto.dart';
import 'transaction_remote_data_source.dart';

/// Backend falso que responde como uma API real: JSON, cursor, latência e
/// falhas sob demanda. Mesma [seed], mesmos dados.
///
/// Os dados ficam em memória, então sem [isOnline] o modo avião não teria
/// efeito no extrato. Com ele, sem rede o backend fica inalcançável como um
/// servidor de verdade.
final class SimulatedTransactionBackend implements TransactionRemoteDataSource {
  SimulatedTransactionBackend({
    required DateTime referenceDate,
    int count = 180,
    int seed = 42,
    this.latency = const Duration(milliseconds: 600),
    this.failureRate = 0,
    Random? failureRandom,
    Future<bool> Function()? isOnline,
  }) : assert(failureRate >= 0 && failureRate <= 1),
       _records = _generate(referenceDate.toUtc(), count, Random(seed)),
       _failureRandom = failureRandom ?? Random(),
       _isOnline = isOnline ?? _alwaysOnline;

  final Duration latency;

  /// Chance de cada chamada falhar, de 0 a 1.
  final double failureRate;

  final List<Map<String, Object?>> _records;
  final Random _failureRandom;
  final Future<bool> Function() _isOnline;

  static Future<bool> _alwaysOnline() async => true;

  @override
  Future<TransactionPageDto> fetchPage({
    String? cursor,
    required int limit,
  }) async {
    await Future<void>.delayed(latency);
    if (!await _isOnline()) throw const NoConnectionException();
    _maybeFail();

    final offset = _decodeCursor(cursor);
    final end = min(offset + limit, _records.length);
    final body = jsonEncode({
      'data': _records.sublist(offset, end),
      'next_cursor': end < _records.length ? 'o$end' : null,
    });

    // Passa por jsonDecode como uma resposta HTTP de verdade passaria.
    return TransactionPageDto.fromJson(
      jsonDecode(body) as Map<String, Object?>,
    );
  }

  void _maybeFail() {
    if (_failureRandom.nextDouble() >= failureRate) return;
    throw switch (_failureRandom.nextInt(3)) {
      0 => const NoConnectionException(),
      1 => const RateLimitException(retryAfter: Duration(seconds: 2)),
      _ => const HttpStatusException(503),
    };
  }

  int _decodeCursor(String? cursor) {
    if (cursor == null) return 0;
    final offset = cursor.startsWith('o')
        ? int.tryParse(cursor.substring(1))
        : null;
    if (offset == null || offset < 0 || offset > _records.length) {
      throw const HttpStatusException(400);
    }
    return offset;
  }

  static List<Map<String, Object?>> _generate(
    DateTime reference,
    int count,
    Random random,
  ) {
    const credits = ['Pix recebido', 'Salário', 'Reembolso', 'TED recebida'];
    const debits = [
      'Mercado',
      'Farmácia',
      'Pix enviado',
      'Conta de luz',
      'Restaurante',
      'Transporte',
      'Assinatura streaming',
    ];
    const channels = ['pix', 'cartao', 'boleto', 'ted'];

    String status() => switch (random.nextInt(100)) {
      < 80 => 'settled',
      < 90 => 'pending',
      < 95 => 'failed',
      _ => 'reversed',
    };

    final records = List.generate(count, (i) {
      final isCredit = random.nextInt(100) < 30;
      final minutesAgo = random.nextInt(120 * 24 * 60);
      return <String, Object?>{
        'id': 'tx_${(i + 1).toString().padLeft(4, '0')}',
        'description': isCredit
            ? credits[random.nextInt(credits.length)]
            : debits[random.nextInt(debits.length)],
        'amount': isCredit
            ? 5000 + random.nextInt(500000)
            : 500 + random.nextInt(60000),
        'direction': isCredit ? 'credit' : 'debit',
        'status': status(),
        'created_at': reference
            .subtract(Duration(minutes: minutesAgo))
            .toIso8601String(),
        'metadata': {'channel': channels[random.nextInt(channels.length)]},
      };
    });

    records.sort(
      (a, b) =>
          (b['created_at']! as String).compareTo(a['created_at']! as String),
    );
    return records;
  }
}
