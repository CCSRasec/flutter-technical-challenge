import 'dart:io';

/// Lê `coverage/lcov.info`, resume por camada e falha se domínio + ViewModels
/// ficarem abaixo do mínimo.
///
/// Uso: dart run tool/coverage_report.dart [mínimo=70]
void main(List<String> args) {
  final minimum = args.isEmpty ? 70.0 : double.parse(args.first);
  final file = File('coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln(
      'coverage/lcov.info não existe. Rode: flutter test --coverage',
    );
    exit(2);
  }

  final files = <String, (int, int)>{};
  String? current;
  var found = 0;
  var hit = 0;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3);
    } else if (line.startsWith('LF:')) {
      found = int.parse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      hit = int.parse(line.substring(3));
    } else if (line == 'end_of_record' && current != null) {
      files[current] = (hit, found);
    }
  }

  bool isViewModel(String f) =>
      f.endsWith('_view_model.dart') || f.endsWith('_store.dart');
  final layers = <String, bool Function(String)>{
    'Domínio': (f) => f.contains('/domain/'),
    'ViewModels': isViewModel,
    'Domínio + ViewModels': (f) => f.contains('/domain/') || isViewModel(f),
    'Dados': (f) => f.contains('/data/'),
    'Core': (f) => f.contains('lib/core/'),
    'Total': (_) => true,
  };

  final report = StringBuffer()
    ..writeln('# Cobertura')
    ..writeln()
    ..writeln('| Camada | Linhas | % |')
    ..writeln('|---|---|---|');
  double? gate;
  for (final MapEntry(key: name, value: test) in layers.entries) {
    var h = 0;
    var f = 0;
    for (final MapEntry(:key, :value) in files.entries) {
      if (!test(key)) continue;
      h += value.$1;
      f += value.$2;
    }
    final pct = f == 0 ? 0.0 : 100 * h / f;
    if (name == 'Domínio + ViewModels') gate = pct;
    report.writeln('| $name | $h/$f | ${pct.toStringAsFixed(1)} |');
  }

  File('coverage/summary.md').writeAsStringSync(report.toString());
  stdout.write(report);

  if (gate! < minimum) {
    stderr.writeln('Domínio + ViewModels abaixo de $minimum%');
    exit(1);
  }
}
