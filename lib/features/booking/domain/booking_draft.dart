import '../../search/domain/trip.dart';
import 'booking.dart';
import 'seat_status.dart';

class BookingDraft {
  final Trip trip;
  final String from, to, mode;
  final List<SeatStatus> seats;
  final List<PassengerDraft> passengers;
  final DateTime heldUntil;
  BookingDraft(
      {required this.trip,
      required this.from,
      required this.to,
      required this.seats,
      required this.passengers,
      required this.mode,
      required this.heldUntil});
  double get total => trip.finalPrice * passengers.length;
}
