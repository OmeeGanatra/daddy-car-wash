import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// Choosing catalogue copy, and what happens when there is none to choose.
///
/// The fallback is the property that matters: it only ever shows up on a phone
/// set to Hindi looking at a row somebody added last week, which is the worst
/// possible place to find out about it.
void main() {
  const english = CatalogueLanguage.english;
  const hindi = CatalogueLanguage('hi');

  group('which columns to ask for', () {
    test('English asks only for the column the catalogue always has', () {
      expect(english.columns('name'), 'name');
    });

    test('Hindi asks for both, because it may have to fall back', () {
      expect(hindi.columns('name'), 'name, name_hi');
      expect(hindi.columns('description'), 'description, description_hi');
    });
  });

  group('which value to show', () {
    final row = {'name': 'Foam Wash', 'name_hi': 'फ़ोम वॉश'};

    test('Hindi shows the translation', () {
      expect(hindi.pick(row, 'name'), 'फ़ोम वॉश');
    });

    test('English shows English, even with a translation sitting there', () {
      expect(english.pick(row, 'name'), 'Foam Wash');
    });

    test('an untranslated row reads in English rather than blank', () {
      // A service added without a line in 06_catalog_hi.sql. Visible and
      // correct beats empty, which reads as a loading bug.
      expect(
        hindi.pick({'name': 'New Service', 'name_hi': null}, 'name'),
        'New Service',
      );
      expect(hindi.pick({'name': 'New Service'}, 'name'), 'New Service');
    });

    test('a genuinely absent field stays absent', () {
      expect(hindi.pick({}, 'name'), isNull);
    });
  });

  group('a quote', () {
    final payload = <String, dynamic>{
      'service_name': 'Foam Wash',
      'service_name_hi': 'फ़ोम वॉश',
      'zone_name': 'South Bombay',
      'zone_name_hi': 'दक्षिण मुंबई',
      'total_paise': 123600,
      'addons': [
        {
          'addon_id': 'a1',
          'label': 'Interior Vacuum',
          'label_hi': 'अंदर वैक्यूम',
          'amount_paise': 14900,
        },
        {
          'addon_id': 'a2',
          'label': 'Tyre Polish',
          'label_hi': null,
          'amount_paise': 9900,
        },
      ],
    };

    List<Map<String, dynamic>> addonsOf(Map<String, dynamic> quote) =>
        (quote['addons']! as List<dynamic>).cast<Map<String, dynamic>>();

    test('comes back in Hindi, add-on labels included', () {
      final localised = hindi.quote(payload);

      expect(localised['service_name'], 'फ़ोम वॉश');
      expect(localised['zone_name'], 'दक्षिण मुंबई');
      expect(addonsOf(localised).first['label'], 'अंदर वैक्यूम');
    });

    test('an untranslated add-on keeps its English label', () {
      expect(addonsOf(hindi.quote(payload)).last['label'], 'Tyre Polish');
    });

    test('is untouched in English', () {
      expect(english.quote(payload), same(payload));
    });

    test('carries every figure through unchanged', () {
      // The names are a display concern. Nothing here may touch the money.
      final localised = hindi.quote(payload);

      expect(localised['total_paise'], 123600);
      expect(addonsOf(localised).first['amount_paise'], 14900);
      expect(addonsOf(localised).last['amount_paise'], 9900);
      expect(addonsOf(localised), hasLength(2));
    });

    test('survives a quote with no add-ons', () {
      expect(hindi.quote({'service_name': 'Foam Wash'})['addons'], isEmpty);
    });
  });
}
