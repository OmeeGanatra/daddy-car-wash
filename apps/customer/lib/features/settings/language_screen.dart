import 'dart:async';

import 'package:customer/features/settings/locale_controller.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which language the app speaks.
///
/// "Match my phone" is the default and the first option, because it is right
/// for most people and because an app that ignores the phone's language
/// setting is an app that made someone choose twice. The override exists
/// because plenty of people run an English phone and would rather read Hindi.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final current = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.languageTitle)),
      body: ListView(
        children: [
          _Option(
            label: s.languageSystem,
            isSelected: current == null,
            onTap: () => ref.read(localeProvider.notifier).set(null),
          ),
          // Each language is written in itself. "Hindi" means nothing to
          // somebody who only reads Hindi, which is exactly the person this
          // screen exists for.
          _Option(
            label: s.languageEnglish,
            isSelected: current?.languageCode == 'en',
            onTap: () =>
                ref.read(localeProvider.notifier).set(const Locale('en')),
          ),
          _Option(
            label: s.languageHindi,
            isSelected: current?.languageCode == 'hi',
            onTap: () =>
                ref.read(localeProvider.notifier).set(const Locale('hi')),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(label, style: context.text.bodyLarge),
    trailing: isSelected
        ? Icon(Icons.check_rounded, color: context.colors.brand)
        : null,
    selected: isSelected,
    onTap: () => unawaited(onTap()),
  );
}
