import 'dart:async';
import 'dart:ui';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which language the app is in.
///
/// Null means "whatever the phone is set to", which is the right default and
/// not the same as English: a phone set to Hindi should open in Hindi without
/// anyone choosing anything. The override exists because plenty of people in
/// India run an English phone and would rather read Hindi, or the reverse.
class LocaleController extends Notifier<Locale?> {
  static const _key = 'customer.locale.v1';

  SharedPreferences? _prefs;

  @override
  Locale? build() {
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    // A stored preference that cannot be read is not worth crashing over; the
    // phone's own language is a perfectly good answer.
    try {
      _prefs = await SharedPreferences.getInstance();
      final code = _prefs?.getString(_key);
      if (code != null && code.isNotEmpty) state = Locale(code);
    } on Object {
      _prefs = null;
    }
  }

  /// Sets the language, or clears the override with null.
  Future<void> set(Locale? locale) async {
    state = locale;
    try {
      _prefs ??= await SharedPreferences.getInstance();
      if (locale == null) {
        await _prefs?.remove(_key);
      } else {
        await _prefs?.setString(_key, locale.languageCode);
      }
    } on Object {
      // The choice still applies to this session. Losing it on restart is a
      // smaller failure than refusing to change language at all.
    }
  }
}

final NotifierProvider<LocaleController, Locale?> localeProvider =
    NotifierProvider<LocaleController, Locale?>(LocaleController.new);

/// The language the app has actually resolved to, as a bare code.
///
/// Overrides `contentLanguageProvider` so catalogue rows — service names,
/// add-on labels, zone names — come back in the same language the interface is
/// in. Resolved rather than read: [localeProvider] holds null for "match my
/// phone", which is a preference, not a language.
///
/// The rule is the one `MaterialApp` applies to `supportedLocales`, kept short
/// because there are two languages: an explicit choice wins, otherwise the
/// phone, and anything we do not have falls back to English — which every row
/// is guaranteed to have. See DECISIONS.md D136.
final contentLanguageOverrideProvider = Provider<CatalogueLanguage>((ref) {
  final chosen = ref.watch(localeProvider)?.languageCode;
  final resolved = chosen ?? PlatformDispatcher.instance.locale.languageCode;
  return CatalogueLanguage(resolved == 'hi' ? 'hi' : 'en');
});
