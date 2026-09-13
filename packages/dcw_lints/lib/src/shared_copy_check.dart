import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:dcw_lints/src/design_system_check.dart';
import 'package:path/path.dart' as p;

/// Finds user-facing copy in code that two apps and the ops console share.
///
/// A model in `dcw_data` cannot reach a Flutter string catalogue, so a
/// sentence written there can only ever be English. It reads as harmless — a
/// `statusLabel` getter looks like part of the model — and it stays invisible
/// until somebody switches the app to Hindi, by which point it is on six
/// screens. That is exactly how it happened here, twice. See D116.
///
/// The test is structural rather than a word list: a member that returns a
/// `String` and builds it out of literal text is composing copy, whatever the
/// words are. A member that returns a key (`'errorNotFound'`), a wire value
/// (`'job_earning'`) or pure interpolation (`'$make $model'`) is not, and is
/// left alone.
class SharedCopyCheck {
  const SharedCopyCheck({this.roots = defaultRoots});

  /// Packages every surface depends on. Apps are not scanned: copy is what an
  /// app is for, and each one has a catalogue to put it in.
  static const List<String> defaultRoots = [
    '/packages/dcw_core/lib/',
    '/packages/dcw_data/lib/',
  ];

  /// Generated code and test fixtures are not hand-written copy.
  static const List<String> exemptSegments = [
    '.g.dart',
    '.freezed.dart',
    '_test.dart',
    '/test/',
    // Fakes exist to stand in for a server in tests; their strings are
    // fixtures, not something a customer reads.
    'fakes.dart',
  ];

  final List<String> roots;

  bool appliesTo(String path) {
    final normalised = path.replaceAll(r'\', '/');
    return roots.any(normalised.contains) &&
        !exemptSegments.any(normalised.contains);
  }

  List<DesignSystemViolation> scanDirectories(Iterable<String> directories) {
    final violations = <DesignSystemViolation>[];
    for (final directory in directories) {
      final dir = Directory(directory);
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (!appliesTo(p.absolute(entity.path))) continue;
        violations.addAll(scanFile(entity.path));
      }
    }
    violations.sort((a, b) {
      final byPath = a.path.compareTo(b.path);
      return byPath != 0 ? byPath : a.line.compareTo(b.line);
    });
    return violations;
  }

  List<DesignSystemViolation> scanFile(String path) {
    final result = parseFile(
      path: p.absolute(path),
      featureSet: FeatureSet.latestLanguageVersion(),
      throwIfDiagnostics: false,
    );
    final visitor = _SharedCopyVisitor(
      path: path,
      lineFor: result.lineInfo.getLocation,
    );
    result.unit.accept(visitor);
    return DesignSystemCheck.withoutSuppressed(
      visitor.violations,
      result.content.split('\n'),
    );
  }
}

class _SharedCopyVisitor extends RecursiveAstVisitor<void> {
  _SharedCopyVisitor({required this.path, required this.lineFor});

  final String path;
  final CharacterLocation Function(int) lineFor;
  final List<DesignSystemViolation> violations = [];

  /// `toString` is a debugger's view of an object, not a reader's. It is
  /// allowed to spell out the class name and is never rendered.
  static const _exemptMembers = {'toString'};

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (_returnsString(node.returnType) &&
        !_exemptMembers.contains(node.name.lexeme)) {
      _checkBody(node.body, node.name.lexeme);
    }
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (_returnsString(node.returnType)) {
      _checkBody(node.functionExpression.body, node.name.lexeme);
    }
    super.visitFunctionDeclaration(node);
  }

  /// A `String`, or a record with a `String` in it.
  ///
  /// `_tierFor` returned `(int, String)` and carried four sentences out of
  /// this package that way, which is how the cancellation copy escaped the
  /// first sweep.
  static bool _returnsString(TypeAnnotation? type) => switch (type) {
    NamedType(:final name) => name.lexeme == 'String',
    RecordTypeAnnotation(:final positionalFields, :final namedFields) =>
      positionalFields.any((f) => _returnsString(f.type)) ||
          (namedFields?.fields ?? const <RecordTypeAnnotationNamedField>[]).any(
            (f) => _returnsString(f.type),
          ),
    _ => false,
  };

  void _checkBody(FunctionBody body, String member) {
    final strings = _LiteralCollector();
    body.accept(strings);
    for (final (node, text, isFragment) in strings.found) {
      if (!(isFragment ? _isInterpolatedCopy(text) : _isCopy(text))) continue;
      final location = lineFor(node.offset);
      violations.add(
        DesignSystemViolation(
          rule: 'dcw_no_copy_in_shared_code',
          path: path,
          line: location.lineNumber,
          column: location.columnNumber,
          snippet: '$member returns ${_quote(text)}',
          correction:
              'Return a code or enum and let each app name it from its own '
              'catalogue — shared code cannot be translated.',
        ),
      );
      // One report per member: a fifteen-arm switch is one decision to move,
      // not fifteen.
      return;
    }
  }

  /// Whether a literal reads as something a person is meant to understand.
  ///
  /// Capitalised, or two words. A key (`errorNotFound`), a wire value
  /// (`job_earning`), a symbol (`%`) and a separator (`, `) are none of those
  /// and are how shared code is supposed to talk.
  static bool _isCopy(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || !RegExp('[A-Za-z]').hasMatch(trimmed)) return false;
    if (RegExp('^[A-Z]').hasMatch(trimmed)) return true;
    return RegExp(r'[A-Za-z]\s+[A-Za-z]').hasMatch(trimmed);
  }

  /// A word set off from an interpolated value by a space.
  ///
  /// The space is what separates prose from a composed identifier. Codes and
  /// names run straight into their value — `'validation.\$field'`,
  /// `'booking:\$id'`, `'\${rate}x'` — while a sentence breathes:
  /// `'\$minutes min'` and `'near \$landmark'` are words a reader reads, and
  /// both are different words in the other language.
  static bool _isInterpolatedCopy(String text) =>
      RegExp('[A-Za-z]').hasMatch(text) && RegExp(r'\s').hasMatch(text);

  static String _quote(String text) {
    final flat = text.replaceAll('\n', ' ').trim();
    return flat.length <= 48 ? '"$flat"' : '"${flat.substring(0, 45)}..."';
  }
}

/// Every string literal in a body, with whether it is part of an
/// interpolation — which is judged more strictly, because text wrapped around
/// a value is a sentence rather than a constant.
class _LiteralCollector extends RecursiveAstVisitor<void> {
  final List<(AstNode, String, bool)> found = [];

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    found.add((node, node.value, false));
    super.visitSimpleStringLiteral(node);
  }

  @override
  void visitInterpolationString(InterpolationString node) {
    // Only the literal halves of `'$hours hr $minutes min'`. The expressions
    // are values, and ' hr ' is the copy around them.
    found.add((node, node.value, true));
    super.visitInterpolationString(node);
  }
}
