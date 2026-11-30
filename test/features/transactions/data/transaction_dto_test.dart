import 'package:extrato_financeiro/features/transactions/data/dtos/transaction_dto.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> validJson() => {
  'id': 'tx_001',
  'description': 'Pix recebido',
  'amount': 105075,
  'direction': 'credit',
  'status': 'settled',
  'created_at': '2026-11-30T23:30:00-03:00',
  'metadata': {'channel': 'pix', 'installments': 3, 'contactless': true},
};

void main() {
  group('TransactionDto.fromJson', () {
    test('lê todos os campos de um JSON válido', () {
      final dto = TransactionDto.fromJson(validJson());

      expect(dto.id, 'tx_001');
      expect(dto.description, 'Pix recebido');
      expect(dto.amount, 105075);
      expect(dto.direction, 'credit');
      expect(dto.status, 'settled');
      expect(dto.createdAt, '2026-11-30T23:30:00-03:00');
    });

    test('converte metadados simples para texto', () {
      expect(TransactionDto.fromJson(validJson()).metadata, {
        'channel': 'pix',
        'installments': '3',
        'contactless': 'true',
      });
    });

    test('ignora metadados nulos ou aninhados', () {
      final json = validJson()
        ..['metadata'] = {
          'ok': 'sim',
          'nulo': null,
          'aninhado': {'a': 1},
          'lista': [1, 2],
        };

      expect(TransactionDto.fromJson(json).metadata, {'ok': 'sim'});
    });

    test('metadados ausentes ou de tipo errado viram mapa vazio', () {
      expect(
        TransactionDto.fromJson(validJson()..remove('metadata')).metadata,
        isEmpty,
      );
      expect(
        TransactionDto.fromJson(validJson()..['metadata'] = 'x').metadata,
        isEmpty,
      );
    });

    for (final campo in [
      'id',
      'description',
      'amount',
      'direction',
      'status',
      'created_at',
    ]) {
      test('rejeita JSON sem "$campo"', () {
        expect(
          () => TransactionDto.fromJson(validJson()..remove(campo)),
          throwsFormatException,
        );
      });
    }

    test('rejeita valor como texto ou decimal', () {
      expect(
        () => TransactionDto.fromJson(validJson()..['amount'] = '1050.75'),
        throwsFormatException,
      );
      expect(
        () => TransactionDto.fromJson(validJson()..['amount'] = 1050.75),
        throwsFormatException,
      );
    });

    test('a mensagem de erro não expõe o valor da transação', () {
      final json = validJson()..remove('status');

      expect(
        () => TransactionDto.fromJson(json),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', contains('tx_001'))
              .having((e) => e.message, 'message', isNot(contains('105075'))),
        ),
      );
    });
  });

  group('TransactionPageDto.fromJson', () {
    test('lê itens e cursor da próxima página', () {
      final page = TransactionPageDto.fromJson({
        'data': [validJson(), validJson()..['id'] = 'tx_002'],
        'next_cursor': 'c2',
      });

      expect(page.items.map((i) => i.id), ['tx_001', 'tx_002']);
      expect(page.nextCursor, 'c2');
    });

    test('cursor nulo ou ausente indica a última página', () {
      expect(
        TransactionPageDto.fromJson({'data': <Object?>[], 'next_cursor': null})
            .nextCursor,
        isNull,
      );
      expect(
        TransactionPageDto.fromJson({'data': <Object?>[]}).nextCursor,
        isNull,
      );
    });

    test('um item inválido invalida a página inteira', () {
      expect(
        () => TransactionPageDto.fromJson({
          'data': [validJson(), validJson()..remove('amount')],
        }),
        throwsFormatException,
      );
    });

    test('rejeita página sem lista, item que não é objeto e cursor errado', () {
      expect(
        () => TransactionPageDto.fromJson({'items': <Object?>[]}),
        throwsFormatException,
      );
      expect(
        () => TransactionPageDto.fromJson({
          'data': ['texto'],
        }),
        throwsFormatException,
      );
      expect(
        () => TransactionPageDto.fromJson({
          'data': <Object?>[],
          'next_cursor': 2,
        }),
        throwsFormatException,
      );
    });
  });
}
