import 'dart:async';

import '../../../core/config.dart';
import '../../search/domain/trip.dart';
import '../../tickets/domain/ticket.dart';
import '../domain/driver_manifest_row.dart';
import '../domain/driver_repository.dart';
import '../domain/driver_trip_utils.dart';

class SupabaseDriverRepository extends DriverRepository {
  static String? _manifestStr(dynamic v) {
    if (v == null) return null;
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }

  Future<String> driverId() async {
    final u = sb.auth.currentUser;
    if (u == null) throw Exception('Authentication required');
    final d = await sb.from('drivers').select('id').eq('user_id', u.id).eq('status', 'active').single();
    return d['id'];
  }

  @override
  Future<List<Trip>> trips() async {
    final id = await driverId();
    final d = await sb
        .from('trips')
        .select(
          '*,companies(name),buses(number_bus),origin_city:cities!trips_origin_city_id_fkey(name),destination_city:cities!trips_destination_city_id_fkey(name)',
        )
        .eq('driver_id', id)
        .inFilter('status', ['scheduled', 'active']).order('departure_datetime', ascending: true);
    final all = (d as List).map((e) => Trip.fromTable(Map<String, dynamic>.from(e))).toList();
    return all.where(isDriverTripUpcoming).toList()..sort((a, b) => a.departure.compareTo(b.departure));
  }

  @override
  Future<List<Trip>> pastTrips({DateTime? from, DateTime? to}) async {
    final id = await driverId();
    var query = sb
        .from('trips')
        .select(
          '*,companies(name),buses(number_bus),origin_city:cities!trips_origin_city_id_fkey(name),destination_city:cities!trips_destination_city_id_fkey(name)',
        )
        .eq('driver_id', id)
        .eq('status', 'completed');
    if (from != null) query = query.gte('departure_datetime', from.toUtc().toIso8601String());
    if (to != null) query = query.lte('departure_datetime', to.toUtc().toIso8601String());
    final d = await query.order('departure_datetime', ascending: false);
    return (d as List).map((e) => Trip.fromTable(Map<String, dynamic>.from(e))).toList();
  }

  @override
  Future<List<DriverManifestRow>> manifest(String tripId) async {
    final r = await sb.rpc<dynamic>('driver_trip_manifest', params: {'p_trip_id': tripId});
    final rows = (r as List).map((e) => DriverManifestRow.fromMap(Map<String, dynamic>.from(e))).toList();
    return _enrichManifestContacts(tripId, rows);
  }

  Future<List<DriverManifestRow>> _enrichManifestContacts(String tripId, List<DriverManifestRow> rows) async {
    if (rows.isEmpty || !rows.any((r) => r.passengerPhone == null || r.nationalId == null)) return rows;
    try {
      final d = await sb
          .from('bookings')
          .select('booking_passengers(id, phone, national_id)')
          .eq('trip_id', tripId)
          .eq('payment_status', 'success')
          .inFilter('booking_status', ['confirmed', 'partially_boarded', 'boarded', 'completed']);
      final contacts = <String, ({String? phone, String? nationalId})>{};
      for (final booking in d as List) {
        final passengers = booking['booking_passengers'];
        if (passengers is! List) continue;
        for (final raw in passengers) {
          final p = Map<String, dynamic>.from(raw as Map);
          final id = p['id']?.toString();
          if (id == null) continue;
          contacts[id] = (
            phone: _manifestStr(p['phone']),
            nationalId: _manifestStr(p['national_id']),
          );
        }
      }
      return rows.map((row) {
        final c = contacts[row.passengerId];
        if (c == null) return row;
        return DriverManifestRow(
          bookingId: row.bookingId,
          bookingStatus: row.bookingStatus,
          ticketMode: row.ticketMode,
          passengerId: row.passengerId,
          passengerName: row.passengerName,
          passengerPhone: row.passengerPhone ?? c.phone,
          nationalId: row.nationalId ?? c.nationalId,
          seatNumber: row.seatNumber,
          ticketId: row.ticketId,
          ticketType: row.ticketType,
          ticketStatus: row.ticketStatus,
          boardedAt: row.boardedAt,
        );
      }).toList();
    } catch (_) {
      return rows;
    }
  }

  @override
  Future<void> completeTrip(String tripId) => sb.rpc('complete_trip', params: {'p_trip_id': tripId});

  @override
  Future<ScanResult> scan(String token, {String? expectedTripId}) async {
    final params = <String, dynamic>{'p_qr_token': token};
    if (expectedTripId != null) params['p_expected_trip_id'] = expectedTripId;
    final r = await sb.rpc<dynamic>('scan_ticket_qr', params: params);
    return ScanResult.fromMap(Map<String, dynamic>.from(r is List ? r.first : r));
  }
}
