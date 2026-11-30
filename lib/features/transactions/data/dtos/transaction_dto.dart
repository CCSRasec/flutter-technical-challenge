/// Espelho do JSON do backend de transações. Só valida tipos.
final class TransactionDto {
  const TransactionDto({
    required this.id,
    required this.description,
    required this.amount,
    required this.direction,
    required this.status,
    required this.createdAt,
    required this.metadata,
  });

  factory TransactionDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'id': final String id,
      'description': final String description,
      'amount': final int amount,
      'direction': final String direction,
      'status': final String status,
      'created_at': final String createdAt,
    }) {
      return TransactionDto(
        id: id,
        description: description,
        amount: amount,
        direction: direction,
        status: status,
        createdAt: createdAt,
        metadata: _readMetadata(json['metadata']),
      );
    }
    // Só o id na mensagem: o restante é dado financeiro e não vai para log.
    throw FormatException('Transação com formato inválido (id: ${json['id']})');
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'description': description,
    'amount': amount,
    'direction': direction,
    'status': status,
    'created_at': createdAt,
    'metadata': metadata,
  };

  final String id;
  final String description;

  /// Em centavos.
  final int amount;
  final String direction;
  final String status;
  final String createdAt;
  final Map<String, String> metadata;

  static Map<String, String> _readMetadata(Object? raw) {
    if (raw is! Map<String, Object?>) return const {};
    return {
      for (final MapEntry(:key, :value) in raw.entries)
        if (value is String || value is num || value is bool) key: '$value',
    };
  }
}

final class TransactionPageDto {
  const TransactionPageDto({required this.items, required this.nextCursor});

  factory TransactionPageDto.fromJson(Map<String, Object?> json) {
    if (json case {'data': final List<Object?> data}) {
      final nextCursor = json['next_cursor'];
      if (nextCursor != null && nextCursor is! String) {
        throw const FormatException('next_cursor inválido');
      }
      return TransactionPageDto(
        items: [
          for (final item in data)
            if (item is Map<String, Object?>)
              TransactionDto.fromJson(item)
            else
              throw const FormatException('Item da lista não é um objeto'),
        ],
        nextCursor: nextCursor as String?,
      );
    }
    throw const FormatException('Página sem a lista "data"');
  }

  final List<TransactionDto> items;
  final String? nextCursor;
}
