import '../dtos/transaction_dto.dart';

/// Lança [NetworkException] em falha de transporte e [FormatException] em
/// resposta malformada.
abstract interface class TransactionRemoteDataSource {
  Future<TransactionPageDto> fetchPage({String? cursor, required int limit});
}
