import '../../../core/app_failure.dart';

class Ticket {
  final String id, bookingId, type, code, qr, status;
  final String? passengerName, passengerId;
  Ticket(
      {required this.id,
      required this.bookingId,
      required this.type,
      required this.code,
      required this.qr,
      required this.status,
      this.passengerName,
      this.passengerId});
  factory Ticket.fromMap(Map<String, dynamic> m) {
    final passenger = m['passenger'] ?? m['booking_passengers'];
    String? passengerName;
    if (passenger is Map<String, dynamic>) passengerName = passenger['full_name'] as String?;
    return Ticket(
        id: m['id'],
        bookingId: m['booking_id'],
        type: m['ticket_type'],
        code: m['ticket_code'],
        qr: m['qr_token'],
        status: m['status'],
        passengerName: passengerName,
        passengerId: m['booking_passenger_id'] as String?);
  }
}

class ScanResult {
  final String scanResult, message;
  final String? bookingId, ticketId, ticketType, bookingStatus, passengerName;
  final int passengerCount;

  /// Set when the scan never reached the server, so nothing is known about the ticket.
  final AppFailure? failure;
  ScanResult(
      {required this.scanResult,
      required this.message,
      this.bookingId,
      this.ticketId,
      this.ticketType,
      this.bookingStatus,
      this.passengerName,
      required this.passengerCount,
      this.failure});
  bool get valid => scanResult == 'valid';
  factory ScanResult.fromMap(Map<String, dynamic> m) => ScanResult(
      scanResult: m['scan_result'],
      bookingId: m['booking_id'],
      ticketId: m['ticket_id'],
      ticketType: m['ticket_type'],
      bookingStatus: m['booking_status'],
      passengerCount: (m['passenger_count'] as num?)?.toInt() ?? 0,
      passengerName: m['passenger_name'] as String?,
      message: m['message'] ?? '');
}
