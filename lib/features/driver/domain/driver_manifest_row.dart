import '../../../core/datetime_utils.dart';

class DriverManifestRow {
  final String bookingId, bookingStatus, ticketMode, passengerId, passengerName, ticketStatus;
  final String? passengerPhone, nationalId, ticketId, ticketType;
  final int? seatNumber;
  final DateTime? boardedAt;
  DriverManifestRow(
      {required this.bookingId,
      required this.bookingStatus,
      required this.ticketMode,
      required this.passengerId,
      required this.passengerName,
      this.passengerPhone,
      this.nationalId,
      this.seatNumber,
      this.ticketId,
      this.ticketType,
      required this.ticketStatus,
      this.boardedAt});
  static String? _pickStr(dynamic v) {
    if (v == null) return null;
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }

  factory DriverManifestRow.fromMap(Map<String, dynamic> m) => DriverManifestRow(
      bookingId: m['booking_id'],
      bookingStatus: m['booking_status'],
      ticketMode: m['ticket_mode'],
      passengerId: m['passenger_id'],
      passengerName: m['passenger_name'] ?? '',
      passengerPhone: _pickStr(m['passenger_phone'] ?? m['phone']),
      nationalId: _pickStr(m['national_id']),
      seatNumber: (m['seat_number'] as num?)?.toInt(),
      ticketId: m['ticket_id'],
      ticketType: m['ticket_type'],
      ticketStatus: m['ticket_status'] ?? '',
      boardedAt: m['boarded_at'] == null ? null : parseApiDateTime(m['boarded_at']));
}
