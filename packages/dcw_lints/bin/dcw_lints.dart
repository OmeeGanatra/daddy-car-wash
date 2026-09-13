import 'dart:io';

import 'package:dcw_lints/dcw_lints.dart';

/// Fails the build on a raw colour or TextStyle outside the design system, or
/// on user-facing copy in code that every surface shares.
///
/// Usage: `dart run dcw_lints [roots...]` — defaults to apps/ and packages/.
void main(List<String> args) {
  final roots = args.isEmpty ? const ['apps', 'packages'] : args;
  final violations = [
    ...const DesignSystemCheck().scanDirectories(roots),
    ...const SharedCopyCheck().scanDirectories(roots),
    ...const ScreenCopyCheck().scanDirectories(roots),
  ];

  if (violations.isEmpty) {
    stdout.writeln('dcw_lints: no violations.');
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
