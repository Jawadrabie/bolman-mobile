import 'dart:async';

import '../../../core/config.dart';
import '../domain/trip.dart';
import '../domain/trip_repository.dart';

class SupabaseCityRepository implements CityRepository {
  @override
  Future<List<City>> cities() async {
    final d = await sb.from('cities').select('id,name').eq('is_active', true).order('name', ascending: true);
    return (d as List).map((e) => City.fromMap(Map<String, dynamic>.from(e))).toList();
  }
}

class SupabaseTripRepository extends TripRepository {
  @override
  Future<List<Trip>> search(String from, String to, DateTime date) async {
    final r = await sb.rpc<dynamic>('search_trips', params: {
      'p_origin_city_id': from,
      'p_destination_city_id': to,
      'p_travel_date': date.toIso8601String().substring(0, 10),
    });
    return (r as List).map((e) => Trip.fromSearch(Map<String, dynamic>.from(e))).toList();
  }

  @override
  Future<List<Trip>> offers() async {
    final d = await sb
        .from('trips')
        .select(
          '*,companies(name),buses(number_bus),origin_city:cities!trips_origin_city_id_fkey(name),destination_city:cities!trips_destination_city_id_fkey(name)',
        )
        .eq('status', 'scheduled')
        .eq('offer_is', true)
        .gte('departure_datetime', DateTime.now().toUtc().toIso8601String())
        .order('departure_datetime', ascending: true)
        .limit(12);
    return _mapScheduledTrips(d);
  }

  /// Scheduled trips ordered by nearest departure (suggestions on home).
  @override
  Future<List<Trip>> upcoming({int limit = 50}) async {
    final d = await sb
        .from('trips')
        .select(
          '*,companies(name),buses(number_bus),origin_city:cities!trips_origin_city_id_fkey(name),destination_city:cities!trips_destination_city_id_fkey(name)',
        )
        .eq('status', 'scheduled')
        .gte('departure_datetime', DateTime.now().toUtc().toIso8601String())
        .order('departure_datetime', ascending: true)
        .limit(limit);
    return _mapScheduledTrips(d);
  }

  /// Home/offers lists — segment IDs are resolved lazily on trip details / booking.
  List<Trip> _mapScheduledTrips(dynamic d) {
    final trips = (d as List).map((e) => Trip.fromTable(Map<String, dynamic>.from(e))).toList()
      ..sort((a, b) => a.departure.compareTo(b.departure));
    return trips;
  }

  @override
  Future<List<TripStop>> stops(String tripId) async {
    final d = await sb
        .from('trip_stops')
        .select(
          'id,trip_id,stop_type,city_id,order_stop,time_arrival,time_departure,is_boarding_allowed,is_dropoff_allowed,cities(name),rest_stops(name)',
        )
        .eq('trip_id', tripId)
        .order('order_stop', ascending: true);
    return (d as List).map((e) => TripStop.fromMap(Map<String, dynamic>.from(e))).toList();
  }
}
