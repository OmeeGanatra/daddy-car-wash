/// Design-system discipline checks.
///
/// The spec requires that no screen file inline a raw colour or TextStyle, and
/// that a lint enforce it. This was first built as a `custom_lint` plugin,
/// which gave in-IDE feedback but pinned `analyzer ^8` — blocking `freezed`,
/// which the spec also mandates, and `melos` before it.
///
/// So the rules moved here: the same AST detection using `analyzer` directly,
/// with a version range wide enough to coexist with everything else. Runs in
/// CI and on pre-push. See DECISIONS.md D040.
library;

export 'src/design_system_check.dart';
export 'src/screen_copy_check.dart';
export 'src/shared_copy_check.dart';
