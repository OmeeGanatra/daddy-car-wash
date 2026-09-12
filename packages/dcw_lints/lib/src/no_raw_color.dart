import 'package:analyzer/error/error.dart' hide LintCode;
import 'package:analyzer/error/listener.dart';
import 'package:custom_lint_builder/custom_lint_builder.dart';

/// Flags a colour literal written outside the design system.
///
/// The spec is explicit that no screen file may inline a raw colour. There is
/// no off-the-shelf rule for this, so it is enforced here — in the IDE as you
/// type, and again in CI.
///
/// Allowed inside `packages/dcw_ui`, which is where tokens are defined, and in
/// tests, where a literal is often the clearest way to assert a rendered
/// colour.
class NoRawColor extends DartLintRule {
  const NoRawColor() : super(code: _code);

  static const _code = LintCode(
    name: 'dcw_no_raw_color',
    problemMessage: 'Raw colour literal outside the design system.',
    correctionMessage:
        'Use a token from dcw_ui (context.colors.…) instead of Color(0x…) '
        'or Colors.…',
    errorSeverity: DiagnosticSeverity.ERROR,
  );

  static bool _isExempt(String path) =>
      path.contains('/packages/dcw_ui/') ||
      path.contains('/test/') ||
      path.endsWith('_test.dart') ||
      path.contains('/widgetbook/') ||
      path.endsWith('.g.dart') ||
      path.endsWith('.freezed.dart');

  @override
  void run(
    CustomLintResolver resolver,
    DiagnosticReporter reporter,
    CustomLintContext context,
  ) {
    if (_isExempt(resolver.path)) return;

    // Color(0xFF0B1B2B), Color.fromARGB(...), Color.fromRGBO(...)
    context.registry.addInstanceCreationExpression((node) {
      final name = node.constructorName.type.element?.name;
      if (name == 'Color') {
        reporter.atNode(node, _code);
      }
    });

    // Colors.red, Colors.black54, and friends.
    context.registry.addPrefixedIdentifier((node) {
      if (node.prefix.name == 'Colors') {
        reporter.atNode(node, _code);
      }
    });
  }
}
