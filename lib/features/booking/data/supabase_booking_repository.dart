import 'dart:async';

import '../../../core/config.dart';
import '../../search/domain/trip.dart';
import '../../tickets/domain/ticket.dart';
import '../domain/booking.dart';
import '../domain/booking_repository.dart';
import '../domain/seat_status.dart';

class SupabaseSeatRepository implements SeatRepository {
  @override
  Future<List<SeatStatus>> status(String trip, String from, String to) async {
    final r = await sb.rpc<dynamic>('get_seats_status_v2', params: {
      'p_trip_id': trip,
      'p_from_trip_stop_id': from,
      'p_to_trip_stop_id': to,
    });
    return (r as List).map((e) => SeatStatus.fromMap(Map<String, dynamic>.from(e))).toList();
  }

  @override
  Future<void> lock(String trip, String from, String to, List<String> seats) => sb.rpc('lock_seats', params: {
        'p_trip_id': trip,
        'p_from_trip_stop_id': from,
        'p_to_trip_stop_id': to,
        'p_bus_seat_ids': seats,
        'p_ttl_minutes': 5,
      });
}

class SupabaseBookingRepository implements BookingRepository {
  @override
  Future<String> confirmWallet({
    required Trip trip,
    required String from,
    required String to,
    required List<String> seats,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  }) async {
    final r = await sb.rpc<dynamic>('confirm_wallet_booking', params: {
      'p_trip_id': trip.id,
      'p_from_trip_stop_id': from,
      'p_to_trip_stop_id': to,
      'p_bus_seat_ids': seats,
      'p_passengers': passengers.map((e) => e.toJson()).toList(),
      'p_ticket_mode': ticketMode,
    });
    return r as String;
  }

  @override
  Future<List<BookingSummary>> mine() async {
    final u = sb.auth.currentUser;
    if (u == null) return [];
    // Filter by booker_user_id so Postgres uses idx_bookings_booker_user_id instead of
    // evaluating can_read_booking() on every row in the table (statement timeout).
    final d = await sb.from('bookings').select('''
id,trip_id,from_trip_stop_id,to_trip_stop_id,count_passengers,payment_status,booking_status,price_total,ticket_mode,rating_value,created_at,
trips(id,company_id,bus_id,status,departure_datetime,expected_arrival_datetime,price,offer_is,price_offer,title_offer,origin_city:cities!trips_origin_city_id_fkey(name),destination_city:cities!trips_destination_city_id_fkey(name))
''').eq('booker_user_id', u.id).order('created_at', ascending: false);
    return (d as List).map((e) => BookingSummary.fromMap(Map<String, dynamic>.from(e))).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<BookingDetails> details(String id) async {
    final d = await sb.from('bookings').select('''
*, trip:trips(*, company:companies(name), bus:buses(number_bus), driver:drivers(id, user:users(full_name)), origin:cities!trips_origin_city_id_fkey(name), destination:cities!trips_destination_city_id_fkey(name)),
booking_passengers(*), booking_seats(*, seat:bus_seats(seat_number)), tickets(*, passenger:booking_passengers(full_name)), payments(*)
''').eq('id', id).single();
    return BookingDetails.fromMap(Map<String, dynamic>.from(d));
  }

  @override
  Future<void> cancel(String id) => sb.rpc('cancel_booking_with_refund', params: {'p_booking_id': id});

  /// Pays an unpaid (pending) booking from the wallet. The RPC assigns seats
  /// when the booking holds none, then issues its tickets.
  @override
  Future<void> payPending(String id) => sb.rpc('pay_pending_booking', params: {'p_booking_id': id});

  @override
  Future<void> modify({
    required String bookingId,
    required String from,
    required String to,
    required List<String> seatIds,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  }) =>
      sb.rpc('modify_booking_before_cutoff', params: {
        'p_booking_id': bookingId,
        'p_from_trip_stop_id': from,
        'p_to_trip_stop_id': to,
        'p_bus_seat_ids': seatIds,
        'p_passengers': passengers.map((e) => e.toJson()).toList(),
        'p_ticket_mode': ticketMode,
      });

  @override
  Future<void> rate(String id, int stars) =>
      sb.rpc('rate_booking', params: {'p_booking_id': id, 'p_rating_value': stars});

  @override
  Future<double?> companyAverageRating(String companyId) async {
    final d = await sb
        .from('bookings')
        .select('rating_value, trip:trips!inner(company_id)')
        .eq('trip.company_id', companyId)
        .eq('booking_status', 'completed')
        .not('rating_value', 'is', null);
    final rows = d as List;
    if (rows.isEmpty) return null;
    final sum = rows.fold<double>(0, (total, row) => total + (row['rating_value'] as num).toDouble());
    return sum / rows.length;
  }

  @override
  Future<List<Ticket>> tickets(String bookingId) async {
    final d = await sb
        .from('tickets')
        .select('*, passenger:booking_passengers(full_name)')
        .eq('booking_id', bookingId)
        .order('created_at', ascending: true);
    return (d as List).map((e) => Ticket.fromMap(Map<String, dynamic>.from(e))).toList();
  }
}
