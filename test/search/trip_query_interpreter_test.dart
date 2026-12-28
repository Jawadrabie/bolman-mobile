import 'dart:async';

import 'package:bolman_mobile/features/search/domain/trip.dart';
import 'package:bolman_mobile/features/search/domain/trip_query.dart';
import 'package:bolman_mobile/features/search/domain/trip_query_interpreter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cities = [City(id: 'alp', name: 'حلب'), City(id: 'dam', name: 'دمشق')];
  final today = DateTime(2026, 5, 13);
  const vague = 'I need to be with my family in the capital for the weekend';

  Future<TripQuery> ask(String text, FutureOr<Map<String, dynamic>> Function() answer) =>
      AssistedTripQueryInterpreter(
        (_, __) async => answer(),
        timeout: const Duration(milliseconds: 50),
      ).interpret(text, cities: cities, today: today);

  test('a sentence the rules understand never reaches the model', () async {
    final q = await ask('من حلب إلى دمشق غداً', () => fail('the model was asked'));
    expect(q.hasRoute, isTrue);
  });

  test('a valid answer fills what the rules could not', () async {
    final q = await ask(
      vague,
      () => {'from_city_id': 'alp', 'to_city_id': 'dam', 'date': '2026-05-15', 'day_part': 'evening'},
    );
    expect(q,
        TripQuery(fromCityId: 'alp', toCityId: 'dam', date: DateTime(2026, 5, 15), dayPart: DayPart.evening));
  });

  test('invented cities, past or far dates and unknown values are dropped', () async {
    final q = await ask(
      vague,
      () => {'from_city_id': 'paris', 'to_city_id': 42, 'date': '2020-01-01', 'day_part': 'teatime'},
    );
    expect(q.isEmpty, isTrue);
    expect((await ask(vague, () => {'date': '2030-01-01'})).date, isNull);
  });

  test('the rules win over the model', () async {
    final q = await ask('to Damascus, soon', () => {'from_city_id': 'alp', 'to_city_id': 'alp'});
    expect((q.fromCityId, q.toCityId), ('alp', 'dam'));
  });

  test('an error or a slow answer falls back to the rules', () async {
    expect((await ask('to Damascus', () => throw Exception('500'))).toCityId, 'dam');
    expect((await ask('to Damascus', () => Completer<Map<String, dynamic>>().future)).toCityId, 'dam');
  });
}
