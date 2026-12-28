import '../../../core/datetime_utils.dart';

class City {
  final String id, name;
  City({required this.id, required this.name});
  factory City.fromMap(Map<String, dynamic> m) => City(id: m['id'], name: m['name']);
}

class Trip {
  final String id, companyId, busId, status, companyName, originName, destinationName;
  final String? driverId,
      busNumber,
      fromStopId,
      toStopId,
      originCityId,
      destinationCityId,
      offerTitle,
      driverName;
  final DateTime departure, arrival;
  final double price;
  final double? offerPrice;
  final bool isOffer;
  final int? availableSeats;
  Trip(
      {required this.id,
      required this.companyId,
      required this.busId,
      required this.status,
      required this.companyName,
      required this.originName,
      required this.destinationName,
      this.driverId,
      this.busNumber,
      this.fromStopId,
      this.toStopId,
      this.originCityId,
      this.destinationCityId,
      this.offerTitle,
      this.driverName,
      required this.departure,
      required this.arrival,
      required this.price,
      this.offerPrice,
      required this.isOffer,
      this.availableSeats});
  double get finalPrice => offerPrice ?? price;
  bool get hasSegment => fromStopId != null && toStopId != null;
  Trip withSegment({String? fromStopId, String? toStopId}) => Trip(
      id: id,
      companyId: companyId,
      busId: busId,
      status: status,
      companyName: companyName,
      originName: originName,
      destinationName: destinationName,
      driverId: driverId,
      busNumber: busNumber,
      fromStopId: fromStopId ?? this.fromStopId,
      toStopId: toStopId ?? this.toStopId,
      originCityId: originCityId,
      destinationCityId: destinationCityId,
      offerTitle: offerTitle,
      driverName: driverName,
      departure: departure,
      arrival: arrival,
      price: price,
      offerPrice: offerPrice,
      isOffer: isOffer,
      availableSeats: availableSeats);
  factory Trip.fromSearch(Map<String, dynamic> m) => Trip(
      id: m['trip_id'],
      companyId: m['company_id'],
      busId: m['bus_id'],
      status: 'scheduled',
      companyName: m['company_name'] ?? '',
      originName: m['from_city_name'] ?? '',
      destinationName: m['to_city_name'] ?? '',
      fromStopId: m['from_trip_stop_id'],
      toStopId: m['to_trip_stop_id'],
      departure: parseApiDateTime(m['departure_time']),
      arrival: parseApiDateTime(m['arrival_time']),
      price: (m['base_price'] as num).toDouble(),
      offerPrice: m['final_price'] == null ? null : (m['final_price'] as num).toDouble(),
      offerTitle: m['title_offer'],
      isOffer: m['offer_is'] ?? false,
      availableSeats: (m['available_seats_count'] as num?)?.toInt(),
      driverName: m['driver_name']);
  factory Trip.fromTable(Map<String, dynamic> m) {
    final c = m['companies'];
    final b = m['buses'];
    final o = m['origin_city'] ?? m['origin'];
    final d = m['destination_city'] ?? m['destination'];
    final dr = m['driver'];
    String? driverName;
    if (dr is Map) {
      final user = dr['user'];
      driverName = user is Map ? user['full_name'] as String? : null;
    }
    return Trip(
        id: m['id'],
        companyId: m['company_id'],
        busId: m['bus_id'],
        driverId: m['driver_id'],
        status: m['status'] ?? 'scheduled',
        companyName: c is Map ? c['name'] ?? '' : m['company_name'] ?? '',
        busNumber: b is Map ? b['number_bus'] : m['bus_number'],
        originName: o is Map ? o['name'] ?? '' : m['origin_name'] ?? '',
        destinationName: d is Map ? d['name'] ?? '' : m['destination_name'] ?? '',
        originCityId: m['origin_city_id'],
        destinationCityId: m['destination_city_id'],
        departure: parseApiDateTime(m['departure_datetime']),
        arrival: parseApiDateTime(m['expected_arrival_datetime']),
        price: (m['price'] as num).toDouble(),
        offerPrice: m['price_offer'] == null ? null : (m['price_offer'] as num).toDouble(),
        offerTitle: m['title_offer'],
        isOffer: m['offer_is'] ?? false,
        driverName: driverName);
  }
}

class TripStop {
  final String id, tripId, stopType, name;
  final String? cityId;
  final int order;
  final DateTime? arrival, departure;
  final bool boarding, dropoff;
  TripStop(
      {required this.id,
      required this.tripId,
      required this.stopType,
      required this.name,
      this.cityId,
      required this.order,
      this.arrival,
      this.departure,
      required this.boarding,
      required this.dropoff});
  factory TripStop.fromMap(Map<String, dynamic> m) {
    final c = m['cities'];
    final r = m['rest_stops'];
    return TripStop(
        id: m['id'],
        tripId: m['trip_id'],
        stopType: m['stop_type'],
        cityId: m['city_id'],
        name: c is Map
            ? c['name'] ?? ''
            : r is Map
                ? r['name'] ?? ''
                : '',
        order: (m['order_stop'] as num).toInt(),
        arrival: m['time_arrival'] == null ? null : parseApiDateTime(m['time_arrival']),
        departure: m['time_departure'] == null ? null : parseApiDateTime(m['time_departure']),
        boarding: m['is_boarding_allowed'] ?? false,
        dropoff: m['is_dropoff_allowed'] ?? false);
  }
}
