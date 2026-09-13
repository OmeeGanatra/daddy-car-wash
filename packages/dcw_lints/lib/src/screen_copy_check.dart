import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:dcw_lints/src/design_system_check.dart';
import 'package:dcw_lints/src/shared_copy_check.dart';
import 'package:path/path.dart' as p;

/// Finds user-facing copy written into a screen instead of its catalogue.
///
/// [SharedCopyCheck] guards the packages, on the reasoning that shared code
/// cannot reach a Flutter catalogue. That left the apps, where the catalogue
/// *is* reachable — and reaching it is optional, which turns out to be the
/// harder problem. Both apps carry complete Hindi translations that their own
/// screens walk straight past: all five booking step titles were sitting in
/// `app_en.arb` and `app_hi.arb` while `BookingStepX.title` returned English
/// literals, so every header in the funnel stayed English in Hindi. See D116,
/// which is the same bug, and D135.
///
/// The test is the same structural one the shared check uses — capitalised, or
/// two words — because the question is identical: would a reader read this?
/// What differs is where copy hides. In a package it is a `String` getter; in
/// a screen it is any literal at all, so every literal is examined and the
/// places that legitimately hold English are exempted instead.
class ScreenCopyCheck {
  const ScreenCopyCheck({this.roots = defaultRoots});

  /// Everything that draws a screen.
  ///
  /// `dcw_ui` is in here because it has a catalogue of its own, `DcwStrings`,
  /// and so is held to the same standard as an app. It was also hiding two of
  /// these: a "Default" badge next to the `addressDefault` key that already
  /// said it, and a Semantics label that interpolated `$vehicleClass` and then
  /// read the characters ".label(context)" aloud to a screen-reader user.
  static const List<String> defaultRoots = [
    '/apps/customer/lib/',
    '/apps/washer/lib/',
    '/packages/dcw_ui/lib/',
  ];

  /// Where English is the right answer.
  static const List<String> exemptSegments = [
    '.g.dart',
    '.freezed.dart',
    '_test.dart',
    '/test/',
    // The generated catalogue. Copy in `app_strings_en.dart` is the copy this
    // rule is trying to move *into* it.
    '/src/l10n/',
    // Both of these report a missing --dart-define to whoever is running the
    // build. There is no customer, no catalogue, and no Hindi: a developer
    // reading "Missing: DCW_SUPABASE_URL" needs the key spelled exactly.
    'bootstrap.dart',
    'main_dev.dart',
    'main_staging.dart',
    'main_prod.dart',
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
    final visitor = _ScreenCopyVisitor(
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

class _ScreenCopyVisitor extends RecursiveAstVisitor<void> {
  _ScreenCopyVisitor({required this.path, required this.lineFor});

  final String path;
  final CharacterLocation Function(int) lineFor;
  final List<DesignSystemViolation> violations = [];

  /// Constructors whose arguments nobody reads.
  ///
  /// A widget key and a log tag are identifiers that happen to be spelled in
  /// letters; translating either would break the thing it identifies.
  static const _opaqueConstructors = {
    'Key',
    'ValueKey',
    'ObjectKey',
    'PageStorageKey',
    'GlobalObjectKey',
    'Symbol',
    'Uri',
    // A format pattern is a grammar, not a sentence. `intl` localises the
    // output; the pattern itself must stay in `intl`'s own vocabulary.
    'DateFormat',
    'NumberFormat',
  };

  /// Calls whose string arguments go to a developer, not a person.
  static const _developerCalls = {'debugPrint', 'print', 'log', 'assert'};

  /// Whether nothing under a call named [name] is read by a person.
  ///
  /// Applied to method invocations as well as constructors because the AST
  /// here is unresolved: `parseFile` cannot tell `Key('x')` from a function
  /// call, so a constructor written without `const` or `new` — which is all of
  /// them, in modern Dart — arrives as a [MethodInvocation].
  static bool _isOpaqueCall(String name) =>
      _opaqueConstructors.contains(name) ||
      _developerCalls.contains(name) ||
      name.endsWith('Error') ||
      name.endsWith('Exception');

  @override
  void visitThrowExpression(ThrowExpression node) {
    // An exception message is read in a stack trace. Deliberately not
    // descended into, rather than exempted literal by literal: everything
    // under a `throw` is diagnostic.
  }

  @override
  void visitAssertStatement(AssertStatement node) {}

  @override
  void visitAssertInitializer(AssertInitializer node) {}

  @override
  void visitAnnotation(Annotation node) {}

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (_isOpaqueCall(node.constructorName.type.name.lexeme)) return;
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_isOpaqueCall(node.methodName.name)) return;
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    _check(node, node.value, interpolated: false);
    super.visitSimpleStringLiteral(node);
  }

  @override
  void visitInterpolationString(InterpolationString node) {
    _check(node, node.value, interpolated: true);
    super.visitInterpolationString(node);
  }

  void _check(AstNode node, String text, {required bool interpolated}) {
    if (!(interpolated ? _isInterpolatedCopy(text) : _isCopy(text))) return;
    final location = lineFor(node.offset);
    violations.add(
      DesignSystemViolation(
        rule: 'dcw_no_copy_in_screens',
        path: path,
        line: location.lineNumber,
        column: location.columnNumber,
        snippet: _quote(text),
        correction:
            'Put it in the ARB catalogue and read it through AppStrings, so '
            'the Hindi build renders Hindi.',
      ),
    );
  }

  /// Whether a literal reads as something a person is meant to understand.
  ///
  /// Identical to the shared check's test, on purpose: one definition of
  /// "copy" across the repo means a waiver and a fix mean the same thing
  /// wherever you are standing.
  static bool _isCopy(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || !RegExp('[A-Za-z]').hasMatch(trimmed)) return false;
    // A path, an asset or a URL is spelled with letters and is not read.
    if (RegExp(r'^[a-z]+:|^/|\.(png|jpg|svg|json|ttf)$').hasMatch(trimmed)) {
      return false;
    }
    if (RegExp('^[A-Z]').hasMatch(trimmed)) return true;
    return RegExp(r'[A-Za-z]\s+[A-Za-z]').hasMatch(trimmed);
  }

  /// A word set off from an interpolated value by a space — `'$minutes min'`,
  /// `'Today, $time'`. An identifier runs straight into its value.
  static bool _isInterpolatedCopy(String text) =>
      RegExp('[A-Za-z]').hasMatch(text) && RegExp(r'\s').hasMatch(text);

  static String _quote(String text) {
    final flat = text.replaceAll('\n', ' ').trim();
    return flat.length <= 48 ? '"$flat"' : '"${flat.substring(0, 45)}..."';
  }
}
