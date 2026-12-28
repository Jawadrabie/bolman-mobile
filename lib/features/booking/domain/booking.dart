import '../../../core/datetime_utils.dart';
import '../../search/domain/trip.dart';
import '../../tickets/domain/ticket.dart';

class PassengerDraft {
  final String fullName, nationalId;
  final String? phone;
  PassengerDraft({required this.fullName, this.phone, required this.nationalId});
  Map<String, dynamic> toJson() => {'full_name': fullName, 'phone': phone, 'national_id': nationalId};
}

class BookingSummary {
  final String id, status, paymentStatus, ticketMode;
  final int count;
  final double total;
  final int? rating;
  final Trip? trip;
  final DateTime createdAt;
  final String? fromStopId, toStopId;
  BookingSummary(
      {required this.id,
      required this.status,
      required this.paymentStatus,
      required this.ticketMode,
      required this.count,
      required this.total,
      this.rating,
      this.trip,
      required this.createdAt,
      this.fromStopId,
      this.toStopId});
  factory BookingSummary.fromMap(Map<String, dynamic> m) => BookingSummary(
      id: m['id'],
      status: m['booking_status'],
      paymentStatus: m['payment_status'],
      ticketMode: m['ticket_mode'],
      count: (m['count_passengers'] as num).toInt(),
      total: (m['price_total'] as num).toDouble(),
      rating: (m['rating_value'] as num?)?.toInt(),
      trip: m['trips'] is Map<String, dynamic>
          ? Trip.fromTable(m['trips'])
          : m['trip'] is Map<String, dynamic>
              ? Trip.fromTable(m['trip'])
              : null,
      createdAt: parseApiDateTime(m['created_at']),
      fromStopId: m['from_trip_stop_id'],
      toStopId: m['to_trip_stop_id']);
}

class BookingPassenger {
  final String id, fullName, nationalId;
  final String? phone;
  BookingPassenger({required this.id, required this.fullName, required this.nationalId, this.phone});
  factory BookingPassenger.fromMap(Map<String, dynamic> m) => BookingPassenger(
      id: m['id'], fullName: m['full_name'] ?? '', nationalId: m['national_id'] ?? '', phone: m['phone']);
}

class BookingSeat {
  final String id;
  final String busSeatId;
  final int? seatNumber;
  BookingSeat({required this.id, required this.busSeatId, this.seatNumber});
  factory BookingSeat.fromMap(Map<String, dynamic> m) {
    final seat = m['seat'] ?? m['bus_seats'];
    return BookingSeat(
        id: m['id'],
        busSeatId: m['bus_seat_id'] ?? '',
        seatNumber: seat is Map ? (seat['seat_number'] as num?)?.toInt() : null);
  }
}

class PaymentRecord {
  final String id, method, status;
  final double amount;
  final DateTime? paidAt;
  PaymentRecord(
      {required this.id, required this.method, required this.status, required this.amount, this.paidAt});
  factory PaymentRecord.fromMap(Map<String, dynamic> m) => PaymentRecord(
      id: m['id'],
      method: m['payment_method'] ?? '',
      status: m['status'] ?? '',
      amount: (m['amount'] as num).toDouble(),
      paidAt: m['paid_at'] == null ? null : parseApiDateTime(m['paid_at']));
}

class BookingDetails {
  final String id, status, paymentStatus, ticketMode;
  final int count;
  final int? rating;
  final double total;
  final String? fromStopId, toStopId;
  final DateTime createdAt;
  final Trip? trip;
  final String? driverName;
  final List<BookingPassenger> passengers;
  final List<BookingSeat> seats;
  final List<Ticket> tickets;
  final List<PaymentRecord> payments;
  BookingDetails(
      {required this.id,
      required this.status,
      required this.paymentStatus,
      required this.ticketMode,
      required this.count,
      required this.total,
      this.rating,
      required this.createdAt,
      this.trip,
      this.fromStopId,
      this.toStopId,
      this.driverName,
      this.passengers = const [],
      this.seats = const [],
      this.tickets = const [],
      this.payments = const []});
  List<int> get seatNumbers => seats.map((e) => e.seatNumber).whereType<int>().toList();
  factory BookingDetails.fromMap(Map<String, dynamic> m) {
    final tripRaw = m['trip'] ?? m['trips'];
    Trip? trip;
    String? driverName;
    if (tripRaw is Map<String, dynamic>) {
      trip = Trip.fromTable(tripRaw);
      final driver = tripRaw['driver'];
      if (driver is Map) {
        final user = driver['user'];
        driverName = user is Map ? user['full_name'] as String? : null;
      }
    }
    final passengers = (m['booking_passengers'] as List? ?? [])
        .map((e) => BookingPassenger.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    final seats = (m['booking_seats'] as List? ?? [])
        .map((e) => BookingSeat.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    final tickets =
        (m['tickets'] as List? ?? []).map((e) => Ticket.fromMap(Map<String, dynamic>.from(e))).toList();
    final payments = (m['payments'] as List? ?? [])
        .map((e) => PaymentRecord.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    return BookingDetails(
        id: m['id'],
        status: m['booking_status'] ?? '',
        paymentStatus: m['payment_status'] ?? '',
        ticketMode: m['ticket_mode'] ?? '',
        count: (m['count_passengers'] as num?)?.toInt() ?? 0,
        total: (m['price_total'] as num).toDouble(),
        rating: (m['rating_value'] as num?)?.toInt(),
        createdAt: parseApiDateTime(m['created_at']),
        trip: trip,
        fromStopId: m['from_trip_stop_id'],
        toStopId: m['to_trip_stop_id'],
        driverName: driverName,
        passengers: passengers,
        seats: seats,
        tickets: tickets,
        payments: payments);
  }
}
