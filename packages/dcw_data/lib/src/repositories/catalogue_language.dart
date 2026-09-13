/// Picks catalogue copy for a language, falling back to English.
///
/// The catalogue carries `name_hi` beside `name` and leaves it null when
/// nothing has been translated yet, so every method here answers English when
/// there is no better answer. That is the whole safety property: a service
/// added without a translation reads in English, which is visible and
/// correct, rather than blank, which looks like a loading bug.
///
/// A class rather than two methods on the repository so the fallback can be
/// tested without a Supabase client — it is the part that must not break, and
/// it is the part that only shows up on a phone set to Hindi. See D136.
class CatalogueLanguage {
  const CatalogueLanguage(this.code);

  /// English: what the catalogue's own columns hold.
  static const english = CatalogueLanguage('en');

  /// A bare language code — `en`, `hi`. Not a full locale tag: the catalogue
  /// has one Hindi, not one per region.
  final String code;

  bool get isEnglish => code == 'en';

  /// The columns of [field] to ask PostgREST for.
  ///
  /// Just `name` in English, `name, name_hi` otherwise. Asking for a column
  /// that does not exist is an error rather than a null, so a language the
  /// catalogue has no columns for must never reach this — which is why the
  /// apps resolve to `en` for anything they do not have.
  String columns(String field) => isEnglish ? field : '$field, ${field}_$code';

  /// The translation in [row] when there is one, the English otherwise.
  String? pick(Map<String, dynamic> row, String field) {
    final translated = isEnglish ? null : row['${field}_$code'];
    return (translated ?? row[field]) as String?;
  }

  /// A `quote_booking` payload with its display names in this language.
  ///
  /// The function returns every name twice, because the figures beside them
  /// must not depend on who is asking. Choosing between them here keeps
  /// `Quote` single-valued, so no screen has to know there was a choice.
  Map<String, dynamic> quote(Map<String, dynamic> json) {
    if (isEnglish) return json;
    final addons = (json['addons'] as List<dynamic>? ?? const <dynamic>[])
        .cast<Map<String, dynamic>>()
        .map((line) => {...line, 'label': pick(line, 'label')})
        .toList();
    return {
      ...json,
      'service_name': pick(json, 'service_name'),
      'zone_name': pick(json, 'zone_name'),
      'addons': addons,
    };
  }
}
