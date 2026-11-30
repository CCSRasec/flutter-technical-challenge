/// Junta chamadas iguais que acontecem ao mesmo tempo numa só.
///
/// Se dois widgets pedem a mesma coisa enquanto a primeira chamada ainda está
/// em andamento, os dois recebem o mesmo `Future`. Terminou, a chave é liberada.
final class InFlight<K, V> {
  final _pending = <K, Future<V>>{};

  bool isRunning(K key) => _pending.containsKey(key);

  Future<V> run(K key, Future<V> Function() call) {
    final existing = _pending[key];
    if (existing != null) return existing;

    final future = Future<V>.sync(call);
    _pending[key] = future;
    return future.whenComplete(() => _pending.remove(key));
  }
}
