import '../../../core/local_user_data.dart';
import 'booking.dart';

typedef Cached<T> = ({T value, DateTime savedAt});

/// Last known upcoming bookings, for when there is no signal.
abstract interface class BookingCache implements LocalUserData {
  Future<void> saveAll(List<BookingSummary> bookings);
  Future<Cached<List<BookingSummary>>?> readAll();
  Future<void> saveDetails(BookingDetails booking);
  Future<Cached<BookingDetails>?> readDetails(String id);
}
