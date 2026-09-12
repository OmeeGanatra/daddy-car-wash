import 'dart:io';

import 'package:dcw_lints/dcw_lints.dart';

/// Fails the build when a raw colour or TextStyle appears outside the design
/// system.
///
/// Usage: `dart run dcw_lints [roots...]` — defaults to apps/ and packages/.
void main(List<String> args) {
  final roots = args.isEmpty ? const ['apps', 'packages'] : args;
  final violations = const DesignSystemCheck().scanDirectories(roots);

  if (violations.isEmpty) {
    stdout.writeln('dcw_lints: no design-system violations.');
    return;
  }

  stderr.writeln('dcw_lints: ${violations.length} violation(s).\n');
  for (final violation in violations) {
    stderr
      ..writeln(violation)
      ..writeln();
  }
  exitCode = 1;
}
