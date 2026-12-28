import 'package:bolman_mobile/features/search/domain/trip.dart';
import 'package:bolman_mobile/features/search/domain/trip_query.dart';
import 'package:bolman_mobile/features/search/domain/trip_query_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cities = [
    for (final c in {
      'dam': 'دمشق',
      'alp': 'حلب',
      'hom': 'حمص',
      'ham': 'حماة',
      'lat': 'اللاذقية',
      'dez': 'دير الزور',
    }.entries)
      City(id: c.key, name: c.value),
  ];
  // A Wednesday.
  final today = DateTime(2026, 5, 13);
  TripQuery parse(String text) => TripQueryParser.parse(text, cities: cities, today: today);
  final tomorrow = DateTime(2026, 5, 14);

  test('understands the two reference sentences the same way', () {
    final expected = TripQuery(fromCityId: 'alp', toCityId: 'dam', date: tomorrow, dayPart: DayPart.morning);
    expect(parse('رحلة من حلب إلى دمشق غداً صباحاً'), expected);
    expect(parse('Aleppo to Damascus tomorrow morning'), expected);
  });

  group('route', () {
    const routes = {
      'من حلب لدمشق': ('alp', 'dam'),
      'من حمص للشام': ('hom', 'dam'),
      'to Damascus from Homs': ('hom', 'dam'),
      'إلى دمشق من حلب': ('alp', 'dam'),
      'حلب دمشق': ('alp', 'dam'),
      'من حماه الى اللاذقيه': ('ham', 'lat'),
      'من دمشق للاذقية': ('dam', 'lat'),
      'HAMA -> Lattakia': ('ham', 'lat'),
      'from Deir ez-Zor to Aleppo': ('dez', 'alp'),
      'من دير الزور إلى حمص': ('dez', 'hom'),
      'دمشق': (null, 'dam'),
      'from Aleppo': ('alp', null),
      'من حلب إلى حلب': (null, 'alp'),
      'to Paris': (null, null),
    };
    for (final r in routes.entries) {
      test(r.key, () {
        final q = parse(r.key);
        expect((q.fromCityId, q.toCityId), r.value);
      });
    }

    test('works when the backend stores English names', () {
      final english = [City(id: 'a', name: 'Aleppo'), City(id: 'd', name: 'Damascus')];
      final q = TripQueryParser.parse('من حلب إلى دمشق', cities: english, today: today);
      expect((q.fromCityId, q.toCityId), ('a', 'd'));
    });

    test('does not find a city inside another word', () {
      expect(parse('حلبي').isEmpty, isTrue);
      expect(parse('hamaland').isEmpty, isTrue);
    });
  });

  group('date', () {
    final dates = <String, DateTime?>{
      'اليوم': today,
      'tonight': today,
      'بكرا': tomorrow,
      'بعد غد': DateTime(2026, 5, 15),
      'the day after tomorrow': DateTime(2026, 5, 15),
      'بعد ٣ أيام': DateTime(2026, 5, 16),
      'in 20 days': DateTime(2026, 6, 2),
      'الجمعة': DateTime(2026, 5, 15),
      'on Monday': DateTime(2026, 5, 18),
      'الأربعاء': today,
      'next Wednesday': DateTime(2026, 5, 20),
      '20/5': DateTime(2026, 5, 20),
      '٢٠/٥/٢٠٢٦': DateTime(2026, 5, 20),
      '2026-06-01': DateTime(2026, 6, 1),
      '1/5': DateTime(2027, 5, 1),
      '31/2': null,
      '20 أيار': DateTime(2026, 5, 20),
      'June 3': DateTime(2026, 6, 3),
      'رحلة': null,
    };
    for (final d in dates.entries) {
      test(d.key, () => expect(parse(d.key).date, d.value));
    }
  });

  group('time of day', () {
    const parts = {
      'الصبح': DayPart.morning,
      'بعد الظهر': DayPart.afternoon,
      'مساءً': DayPart.evening,
      'evening': DayPart.evening,
      'الليلة': DayPart.night,
      'حلب': null,
    };
    for (final p in parts.entries) {
      test(p.key, () => expect(parse(p.key).dayPart, p.value));
    }

    test('night covers both sides of midnight', () {
      expect(DayPart.night.contains(DateTime(2026, 1, 1, 23)), isTrue);
      expect(DayPart.night.contains(DateTime(2026, 1, 1, 3)), isTrue);
      expect(DayPart.night.contains(DateTime(2026, 1, 1, 5)), isFalse);
    });
  });

  test('empty, symbol-only and very long input is safe', () {
    expect(parse('').isEmpty, isTrue);
    expect(parse('!!! / - ؟').isEmpty, isTrue);
    expect(parse('${'x' * 5000} من حلب').isEmpty, isTrue);
  });
}
