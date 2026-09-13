import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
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
