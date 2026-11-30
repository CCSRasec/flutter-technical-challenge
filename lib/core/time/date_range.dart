/// Intervalo meio-aberto em UTC: inclui [start], exclui [end].
final class DateRange {
  DateRange({required this.start, required this.end}) {
    if (!start.isUtc || !end.isUtc) {
      throw ArgumentError('DateRange exige datas em UTC');
    }
    if (!start.isBefore(end)) {
      throw ArgumentError('start precisa ser anterior a end');
    }
  }

  final DateTime start;
  final DateTime end;

  bool contains(DateTime instant) =>
      !instant.isBefore(start) && instant.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
