import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:path/path.dart' as p;

/// A single rule violation.
class DesignSystemViolation {
  const DesignSystemViolation({
    required this.rule,
    required this.path,
    required this.line,
    required this.column,
    required this.snippet,
    required this.correction,
  });

  final String rule;
  final String path;
  final int line;
  final int column;
  final String snippet;
  final String correction;

  @override
  String toString() =>
      '$path:$line:$column  $rule\n'
      '    $snippet\n'
      '    $correction';
}

/// Scans Dart sources for raw colours and text styles outside the design
/// system.
class DesignSystemCheck {
  const DesignSystemCheck({this.exemptSegments = defaultExemptSegments});

  /// Paths containing any of these are skipped.
  ///
  /// `dcw_ui` defines the tokens, so it is where the raw values belong. Tests
  /// often assert against a literal colour, and generated files are not
  /// hand-written.
  static const List<String> defaultExemptSegments = [
    '/packages/dcw_ui/',
    '/test/',
    // A *_test.dart file is a test wherever it lives, not only under test/.
    '_test.dart',
    '/tools/widgetbook/',
    '.g.dart',
    '.freezed.dart',
    '/.dart_tool/',
    '/build/',
    // Third-party code vendored into the platform folders. Flutter symlinks
    // plugin sources under ios/.symlinks, and their example apps are full of
    // raw colours that are none of our business.
    '/.symlinks/',
    '/ios/Pods/',
    '/android/.gradle/',
    '/Pods/',
  ];

  final List<String> exemptSegments;

  bool isExempt(String path) {
    final normalised = path.replaceAll(r'\', '/');
    return exemptSegments.any(normalised.contains);
  }

  /// Scans every `.dart` file beneath [roots].
  List<DesignSystemViolation> scanDirectories(Iterable<String> roots) {
    final violations = <DesignSystemViolation>[];
    for (final root in roots) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (isExempt(p.absolute(entity.path))) continue;
        violations.addAll(scanFile(entity.path));
      }
    }
    violations.sort((a, b) {
      final byPath = a.path.compareTo(b.path);
      return byPath != 0 ? byPath : a.line.compareTo(b.line);
    });
    return violations;
  }

  /// Scans one file.
  ///
  /// Parsed syntactically rather than resolved: the patterns are structural,
  /// so there is no need to pay for full type resolution, and the check stays
  /// fast enough for a pre-push hook.
  List<DesignSystemViolation> scanFile(String path) {
    final result = parseFile(
      path: p.absolute(path),
      featureSet: FeatureSet.latestLanguageVersion(),
      throwIfDiagnostics: false,
    );

    final visitor = _DesignSystemVisitor(
      path: path,
      lineFor: result.lineInfo.getLocation,
    );
    result.unit.accept(visitor);
    return withoutSuppressed(visitor.violations, result.content.split('\n'));
  }

  /// Drops the violations whose rule is waived above them.
  ///
  /// Shared with the other checks in this package so a waiver means the same
  /// thing everywhere, and so a second rule cannot ship a looser one.
  static List<DesignSystemViolation> withoutSuppressed(
    List<DesignSystemViolation> violations,
    List<String> lines,
  ) => violations.where((v) => !_isSuppressed(v, lines)).toList();

  /// Whether the comment block directly above [violation] waives its rule.
  ///
  /// A rule with no escape hatch does not get obeyed; it gets worked around,
  /// and the workaround is worse than the thing the rule forbade. The reason
  /// is mandatory so that a waiver has to be argued rather than pasted, and it
  /// names its rule so a blanket one cannot hide a second, unrelated problem.
  ///
  /// The whole contiguous comment block counts, because a reason worth giving
  /// rarely fits on one line and nobody should have to choose between an
  /// explanation and a working waiver.
  static bool _isSuppressed(
    DesignSystemViolation violation,
    List<String> lines,
  ) {
    for (var i = violation.line - 2; i >= 0 && i < lines.length; i--) {
      final line = lines[i].trim();
      if (!line.startsWith('//')) return false;
      final match = _waiver.firstMatch(line);
      if (match == null) continue;
      return match.group(1) == violation.rule &&
          match.group(2)!.trim().length >= 12;
    }
    return false;
  }

  static final _waiver = RegExp(r'//\s*dcw-lint-ignore:\s*(\S+)\s+—(.*)$');
}

class _DesignSystemVisitor extends RecursiveAstVisitor<void> {
  _DesignSystemVisitor({required this.path, required this.lineFor});

  final String path;
  final CharacterLocation Function(int) lineFor;
  final List<DesignSystemViolation> violations = [];

  void _report(
    AstNode node,
    String rule,
    String snippet,
    String correction,
  ) {
    final location = lineFor(node.offset);
    violations.add(
      DesignSystemViolation(
        rule: rule,
        path: path,
        line: location.lineNumber,
        column: location.columnNumber,
        snippet: snippet,
        correction: correction,
      ),
    );
  }

  /// Flags a banned type by name, whichever AST shape it arrived in.
  void _check(AstNode node, String typeName) {
    if (typeName == 'Color') {
      _report(
        node,
        'dcw_no_raw_color',
        node.toSource(),
        'Use a token: context.colors.…',
      );
    } else if (typeName == 'TextStyle') {
      _report(
        node,
        'dcw_no_raw_text_style',
        node.toSource(),
        'Use a token: context.text.… (copyWith to vary one property)',
      );
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    // Explicit `new Color(…)` or `const Color(…)`.
    _check(node, node.constructorName.type.name.lexeme);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // A syntactic parse cannot tell `Color(0xFF…)` from a function call, so an
    // implicit-const constructor invocation arrives here rather than as an
    // InstanceCreationExpression. Matching on the capitalised callee name is
    // reliable enough, and far cheaper than resolving the whole program.
    final target = node.target;
    if (target == null) {
      _check(node, node.methodName.name);
    } else if (target is SimpleIdentifier) {
      // Named constructors: Color.fromARGB(…), Color.fromRGBO(…).
      _check(node, target.name);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.prefix.name == 'Colors') {
      _report(
        node,
        'dcw_no_raw_color',
        node.toSource(),
        'Use a token: context.colors.…',
      );
    }
    super.visitPrefixedIdentifier(node);
  }
}
