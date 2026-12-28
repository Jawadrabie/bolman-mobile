import '../../search/domain/trip.dart';
import 'seat_status.dart';

class SeatsArgs {
  final Trip trip;
  SeatsArgs(this.trip);
}

class PassArgs {
  final Trip trip;
  final String from, to;
  final List<SeatStatus> seats;
  final DateTime heldUntil;
  PassArgs(this.trip, this.from, this.to, this.seats, this.heldUntil);
}
