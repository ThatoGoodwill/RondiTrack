import 'dart:io';

/// Lcov guard: generated .g.dart and .freezed.dart are never part of the
/// authored-Dart denominator.
void main(List<String> args) {
  final floor = args.isEmpty ? 10.0 : double.parse(args.first);
  final lcov = File('coverage/lcov.info');
  if (!lcov.existsSync()) {
    stderr.writeln('Missing coverage/lcov.info; run flutter test --coverage.');
    exit(1);
  }
  var covered = 0;
  var total = 0;
  var excluded = false;
  for (final line in lcov.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      excluded = line.contains('.g.dart') || line.contains('.freezed.dart');
    } else if (line.startsWith('DA:') && !excluded) {
      final parts = line.substring(3).split(',');
      total++;
      if (int.parse(parts[1]) > 0) covered++;
    }
  }
  if (total == 0) {
    stderr.writeln('No authored source lines in coverage.');
    exit(1);
  }
  final percent = 100 * covered / total;
  stdout.writeln('Coverage of authored Dart: '
      '${percent.toStringAsFixed(1)}% ($covered/$total); floor $floor%.');
  if (percent < floor) exit(1);
}
