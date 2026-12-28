import 'package:equatable/equatable.dart';

enum DayPart {
  morning(5, 12),
  afternoon(12, 17),
  evening(17, 21),
  night(21, 5);

  const DayPart(this.startHour, this.endHour);
  final int startHour, endHour;

  /// [night] wraps around midnight.
  bool contains(DateTime time) => startHour < endHour
      ? time.hour >= startHour && time.hour < endHour
      : time.hour >= startHour || time.hour < endHour;
}

/// What a free-text search was understood to mean. Unknown parts stay null.
class TripQuery extends Equatable {
  const TripQuery({this.fromCityId, this.toCityId, this.date, this.dayPart});

  final String? fromCityId, toCityId;
  final DateTime? date;
  final DayPart? dayPart;

  bool get hasRoute => fromCityId != null && toCityId != null;
  bool get isEmpty => fromCityId == null && toCityId == null && date == null && dayPart == null;

  @override
  List<Object?> get props => [fromCityId, toCityId, date, dayPart];
}
