import '../data/models.dart';

/// Fills [Trip.fromStopId]/[toStopId] using an already-loaded route (e.g. trip details).
Trip resolveTripSegment(Trip trip, List<TripStop> route) {
  if (trip.hasSegment) return trip;

  final cityStops = route.where((s) => s.stopType == 'city').toList()
    ..sort((a, b) => a.order.compareTo(b.order));
  if (cityStops.isEmpty) return trip;

  final originId = _normId(trip.originCityId);
  final destId = _normId(trip.destinationCityId);
  TripStop? fromStop;
  TripStop? toStop;

  if (originId != null && destId != null) {
    for (final s in cityStops) {
      final cityId = _normId(s.cityId);
      if (cityId == originId && s.boarding) {
        if (fromStop == null || s.order < fromStop.order) fromStop = s;
      }
      if (cityId == destId && s.dropoff) {
        if (toStop == null || s.order > toStop.order) toStop = s;
      }
    }
    fromStop ??= _pickCityStop(cityStops, originId, pickMinOrder: true);
    toStop ??= _pickCityStop(cityStops, destId, pickMinOrder: false);
  }

  fromStop ??= cityStops.first;
  toStop ??= cityStops.last;
  if (fromStop.order >= toStop.order) return trip;
  return trip.withSegment(fromStopId: fromStop.id, toStopId: toStop.id);
}

String? _normId(String? id) => id?.trim().toLowerCase();

TripStop? _pickCityStop(List<TripStop> cityStops, String cityId, {required bool pickMinOrder}) {
  TripStop? picked;
  for (final s in cityStops) {
    if (_normId(s.cityId) != cityId) continue;
    if (picked == null) {
      picked = s;
      continue;
    }
    if (pickMinOrder ? s.order < picked.order : s.order > picked.order) picked = s;
  }
  return picked;
}
