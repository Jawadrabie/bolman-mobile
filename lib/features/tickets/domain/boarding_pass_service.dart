import '../../../core/local_user_data.dart';
import '../../booking/domain/booking.dart';

/// The native boarding pass: ticket, widget and reminder that work offline.
abstract interface class BoardingPassService implements LocalUserData {
  /// False where there is no native screen (iOS, web, desktop).
  bool get isSupported;

  /// Booking ids whose tickets are stored on this phone.
  Stream<Set<String>> get savedBookings;

  /// Stores the tickets of an upcoming booking and removes those of any other.
  Future<void> sync(BookingDetails booking);
  Future<void> remove(String bookingId);
  Future<void> open(String bookingId);
}

class NoBoardingPassService implements BoardingPassService {
  const NoBoardingPassService();

  @override
  bool get isSupported => false;

  @override
  Stream<Set<String>> get savedBookings => const Stream.empty();

  @override
  Future<void> sync(BookingDetails booking) async {}

  @override
  Future<void> remove(String bookingId) async {}

  @override
  Future<void> open(String bookingId) async {}

  @override
  Future<void> clear() async {}
}
