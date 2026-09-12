import 'package:analyzer/error/error.dart' hide LintCode;
import 'package:analyzer/error/listener.dart';
import 'package:custom_lint_builder/custom_lint_builder.dart';

/// Flags a `TextStyle(...)` constructed outside the design system.
///
/// Typography is a ramp, not a per-screen decision. A one-off TextStyle is how
/// a product ends up with eleven slightly different body sizes.
class NoRawTextStyle extends DartLintRule {
  const NoRawTextStyle() : super(code: _code);

  static const _code = LintCode(
    name: 'dcw_no_raw_text_style',
    problemMessage: 'TextStyle constructed outside the design system.',
    correctionMessage:
        'Use a token from dcw_ui (context.text.…). To vary one property, '
        'call copyWith on a token.',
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

    context.registry.addInstanceCreationExpression((node) {
      if (node.constructorName.type.element?.name == 'TextStyle') {
        reporter.atNode(node, _code);
      }
    });
  }
}
