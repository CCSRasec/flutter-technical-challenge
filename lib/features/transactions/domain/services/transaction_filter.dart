import '../../../../core/time/date_range.dart';
import '../entities/transaction.dart';

/// Critérios combinados do extrato. Critério vazio não filtra.
final class TransactionFilter {
  TransactionFilter({
    this.type,
    Set<TransactionStatus> statuses = const {},
    this.period,
    String query = '',
  }) : statuses = Set.unmodifiable(statuses),
       query = _limit(normalize(query));

  static final none = TransactionFilter();

  static const maxQueryLength = 50;

  final TransactionType? type;
  final Set<TransactionStatus> statuses;
  final DateRange? period;

  /// Já normalizada: minúscula, sem acento e sem espaço sobrando.
  final String query;

  bool matches(Transaction t) {
    if (type != null && t.type != type) return false;
    if (statuses.isNotEmpty && !statuses.contains(t.status)) return false;
    if (period != null && !period!.contains(t.occurredAt)) return false;
    if (query.isNotEmpty && !normalize(t.description).contains(query)) {
      return false;
    }
    return true;
  }

  List<Transaction> apply(Iterable<Transaction> transactions) =>
      transactions.where(matches).toList(growable: false);

  /// Busca tolerante: "farmacia" encontra "Farmácia".
  static String normalize(String text) {
    final collapsed = text.trim().toLowerCase().replaceAll(_spaces, ' ');
    return collapsed.replaceAllMapped(
      _accented,
      (m) => _plain[_accentedChars.indexOf(m[0]!)],
    );
  }

  static String _limit(String query) => query.length > maxQueryLength
      ? query.substring(0, maxQueryLength)
      : query;

  static final _spaces = RegExp(r'\s+');
  static const _accentedChars = 'áàâãäéèêëíìîïóòôõöúùûüç';
  static const _plain = 'aaaaaeeeeiiiiooooouuuuc';
  static final _accented = RegExp('[$_accentedChars]');
}
