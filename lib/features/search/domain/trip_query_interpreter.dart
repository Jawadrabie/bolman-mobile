import 'trip.dart';
import 'trip_query.dart';
import 'trip_query_parser.dart';

abstract interface class TripQueryInterpreter {
  Future<TripQuery> interpret(String text, {required List<City> cities, required DateTime today});
}

class LocalTripQueryInterpreter implements TripQueryInterpreter {
  const LocalTripQueryInterpreter();

  @override
  Future<TripQuery> interpret(String text, {required List<City> cities, required DateTime today}) async =>
      TripQueryParser.parse(text, cities: cities, today: today);
}

/// Asks a language model only for what the rules could not work out.
///
/// The model's answer is treated as untrusted input: anything that is not a
/// known city or a sensible date is dropped, and the rules always win.
class AssistedTripQueryInterpreter implements TripQueryInterpreter {
  const AssistedTripQueryInterpreter(this._ask, {this.timeout = const Duration(seconds: 8)});

  /// Sends the text and returns the decoded JSON answer.
  final Future<Map<String, dynamic>> Function(String text, DateTime today) _ask;
  final Duration timeout;

  static const _furthestDays = 90;

  @override
  Future<TripQuery> interpret(String text, {required List<City> cities, required DateTime today}) async {
    final byRules = TripQueryParser.parse(text, cities: cities, today: today);
    if (byRules.hasRoute && byRules.date != null) return byRules;
    if (text.trim().isEmpty || text.length > TripQueryParser.maxInputLength) return byRules;
    try {
      final answer = await _ask(text, today).timeout(timeout);
      final from = byRules.fromCityId ?? _city(answer['from_city_id'], cities);
      final to = byRules.toCityId ?? _city(answer['to_city_id'], cities);
      return TripQuery(
        fromCityId: from == to ? byRules.fromCityId : from,
        toCityId: from == to ? byRules.toCityId : to,
        date: byRules.date ?? _date(answer['date'], today),
        dayPart: byRules.dayPart ?? DayPart.values.asNameMap()[answer['day_part']],
      );
    } catch (_) {
      return byRules;
    }
  }

  String? _city(Object? id, List<City> cities) => cities.any((c) => c.id == id) ? id as String : null;

  DateTime? _date(Object? value, DateTime today) {
    final parsed = value is String ? DateTime.tryParse(value) : null;
    if (parsed == null) return null;
    final day = DateTime(parsed.year, parsed.month, parsed.day);
    final first = DateTime(today.year, today.month, today.day);
    final last = DateTime(today.year, today.month, today.day + _furthestDays);
    return day.isBefore(first) || day.isAfter(last) ? null : day;
  }
}
