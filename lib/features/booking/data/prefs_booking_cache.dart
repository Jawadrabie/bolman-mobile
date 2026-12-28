import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/datetime_utils.dart';
import '../../search/domain/trip.dart';
import '../../tickets/domain/ticket.dart';
import '../domain/booking.dart';
import '../domain/booking_cache.dart';

/// Stores bookings as JSON in the shape the `fromMap` constructors read.
///
/// National IDs and phone numbers are not written to the device.
class PrefsBookingCache implements BookingCache {
  PrefsBookingCache({DateTime Function()? clock}) : _now = clock ?? syriaNow;

  static const _listKey = 'booking_cache.list';
  static const _detailsPrefix = 'booking_cache.details.';

  final DateTime Function() _now;

  bool _worthKeeping(Trip? trip, String status) =>
      trip != null && status != 'cancelled' && status != 'completed' && trip.arrival.isAfter(_now());

  Future<void> _write(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode({'saved_at': _utc(_now()), 'value': value}));
  }

  Future<Cached<T>?> _read<T>(String key, T Function(dynamic) decode) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return (value: decode(json['value']), savedAt: parseApiDateTime(json['saved_at']));
    } on Object {
      // Written by another app version. A cache can simply start again.
      await prefs.remove(key);
      return null;
    }
  }

  @override
  Future<void> saveAll(List<BookingSummary> bookings) async {
    final kept = [
      for (final b in bookings)
        if (_worthKeeping(b.trip, b.status)) b,
    ];
    await _write(_listKey, [for (final b in kept) _summaryToMap(b)]);
    // Drop details of bookings that were cancelled or have finished.
    final prefs = await SharedPreferences.getInstance();
    final keep = {for (final b in kept) '$_detailsPrefix${b.id}'};
    for (final key in prefs.getKeys().where((k) => k.startsWith(_detailsPrefix) && !keep.contains(k))) {
      await prefs.remove(key);
    }
  }

  @override
  Future<Cached<List<BookingSummary>>?> readAll() => _read(
        _listKey,
        (v) => [for (final m in v as List) BookingSummary.fromMap(m as Map<String, dynamic>)],
      );

  @override
  Future<void> saveDetails(BookingDetails booking) async {
    if (_worthKeeping(booking.trip, booking.status)) {
      await _write('$_detailsPrefix${booking.id}', _detailsToMap(booking));
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_detailsPrefix${booking.id}');
    }
  }

  @override
  Future<Cached<BookingDetails>?> readDetails(String id) =>
      _read('$_detailsPrefix$id', (v) => BookingDetails.fromMap(v as Map<String, dynamic>));

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith('booking_cache.'))) {
      await prefs.remove(key);
    }
  }
}

String _utc(DateTime syriaTime) => syriaWallClockToUtc(syriaTime).toIso8601String();

Map<String, dynamic> _tripToMap(Trip t) => {
      'id': t.id,
      'company_id': t.companyId,
      'bus_id': t.busId,
      'status': t.status,
      'company_name': t.companyName,
      'bus_number': t.busNumber,
      'origin_name': t.originName,
      'destination_name': t.destinationName,
      'departure_datetime': _utc(t.departure),
      'expected_arrival_datetime': _utc(t.arrival),
      'price': t.price,
      'price_offer': t.offerPrice,
      'offer_is': t.isOffer,
    };

Map<String, dynamic> _summaryToMap(BookingSummary b) => {
      'id': b.id,
      'booking_status': b.status,
      'payment_status': b.paymentStatus,
      'ticket_mode': b.ticketMode,
      'count_passengers': b.count,
      'price_total': b.total,
      'rating_value': b.rating,
      'trip': b.trip == null ? null : _tripToMap(b.trip!),
      'created_at': _utc(b.createdAt),
      'from_trip_stop_id': b.fromStopId,
      'to_trip_stop_id': b.toStopId,
    };

Map<String, dynamic> _ticketToMap(Ticket t) => {
      'id': t.id,
      'booking_id': t.bookingId,
      'ticket_type': t.type,
      'ticket_code': t.code,
      'qr_token': t.qr,
      'status': t.status,
      'booking_passenger_id': t.passengerId,
      'passenger': {'full_name': t.passengerName},
    };

Map<String, dynamic> _detailsToMap(BookingDetails b) => {
      'id': b.id,
      'booking_status': b.status,
      'payment_status': b.paymentStatus,
      'ticket_mode': b.ticketMode,
      'count_passengers': b.count,
      'price_total': b.total,
      'rating_value': b.rating,
      'trip': b.trip == null ? null : _tripToMap(b.trip!),
      'created_at': _utc(b.createdAt),
      'from_trip_stop_id': b.fromStopId,
      'to_trip_stop_id': b.toStopId,
      'booking_passengers': [
        for (final p in b.passengers) {'id': p.id, 'full_name': p.fullName},
      ],
      'booking_seats': [
        for (final s in b.seats)
          {
            'id': s.id,
            'bus_seat_id': s.busSeatId,
            'seat': {'seat_number': s.seatNumber},
          },
      ],
      'tickets': [for (final t in b.tickets) _ticketToMap(t)],
    };
