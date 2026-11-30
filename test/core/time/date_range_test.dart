import 'package:extrato_financeiro/core/time/date_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final novembro = DateRange(
    start: DateTime.utc(2026, 11),
    end: DateTime.utc(2026, 12),
  );

  test('inclui o instante exato do início', () {
    expect(novembro.contains(DateTime.utc(2026, 11)), isTrue);
  });

  test('exclui o instante exato do fim', () {
    expect(novembro.contains(DateTime.utc(2026, 12)), isFalse);
  });

  test('inclui o último instante antes do fim', () {
    expect(
      novembro.contains(DateTime.utc(2026, 11, 30, 23, 59, 59, 999)),
      isTrue,
    );
  });

  test('exclui o instante logo antes do início', () {
    expect(
      novembro.contains(DateTime.utc(2026, 10, 31, 23, 59, 59, 999)),
      isFalse,
    );
  });

  test('rejeita fim antes ou igual ao início', () {
    final dia = DateTime.utc(2026, 11);

    expect(() => DateRange(start: dia, end: dia), throwsArgumentError);
    expect(
      () => DateRange(start: dia, end: dia.subtract(const Duration(days: 1))),
      throwsArgumentError,
    );
  });

  test('rejeita datas fora de UTC', () {
    expect(
      () => DateRange(start: DateTime(2026, 11), end: DateTime.utc(2026, 12)),
      throwsArgumentError,
    );
    expect(
      () => DateRange(start: DateTime.utc(2026, 11), end: DateTime(2026, 12)),
      throwsArgumentError,
    );
  });
}
