import 'trip.dart';
import 'trip_segment.dart';

abstract interface class CityRepository {
  Future<List<City>> cities();
}

abstract class TripRepository {
  Future<List<Trip>> search(String from, String to, DateTime date);
  Future<List<Trip>> offers();
  Future<List<Trip>> upcoming({int limit = 50});
  Future<List<TripStop>> stops(String tripId);

  /// Fills the segment of trips that were loaded without the search RPC.
  Future<Trip> ensureSegment(Trip trip) async =>
      trip.hasSegment ? trip : resolveTripSegment(trip, await stops(trip.id));
}
