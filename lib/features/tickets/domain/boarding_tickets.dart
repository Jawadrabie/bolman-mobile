import '../../booking/domain/booking.dart';
import 'ticket.dart';

/// Whether the booking still gives someone a seat on a bus that has not arrived.
bool isBoardable(BookingDetails booking, DateTime now) =>
    const {'confirmed', 'partially_boarded'}.contains(booking.status) &&
    booking.paymentStatus == 'success' &&
    booking.trip != null &&
    booking.trip!.departure.isAfter(now);

/// The seat of an individual ticket, or every seat for a group ticket.
///
/// Passengers and seats are created in the same order, one seat each.
List<int> seatsOfTicket(BookingDetails booking, Ticket ticket) {
  final seats = booking.seatNumbers;
  if (ticket.type != 'individual') return seats;
  final index = booking.passengers.indexWhere((p) => p.id == ticket.passengerId);
  return index >= 0 && index < seats.length ? [seats[index]] : const [];
}
