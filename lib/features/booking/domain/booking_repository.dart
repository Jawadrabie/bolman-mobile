import '../../search/domain/trip.dart';
import '../../tickets/domain/ticket.dart';
import 'booking.dart';
import 'seat_status.dart';

abstract interface class SeatRepository {
  Future<List<SeatStatus>> status(String trip, String from, String to);
  Future<void> lock(String trip, String from, String to, List<String> seats);
}

abstract interface class BookingRepository {
  Future<String> confirmWallet({
    required Trip trip,
    required String from,
    required String to,
    required List<String> seats,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  });
  Future<List<BookingSummary>> mine();
  Future<BookingDetails> details(String id);
  Future<void> cancel(String id);
  Future<void> payPending(String id);
  Future<void> modify({
    required String bookingId,
    required String from,
    required String to,
    required List<String> seatIds,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  });
  Future<void> rate(String id, int stars);
  Future<double?> companyAverageRating(String companyId);
  Future<List<Ticket>> tickets(String bookingId);
}
