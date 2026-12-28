/// Booking rules shared by the UI, demo mode and the tests.
///
/// The server enforces the same rules and stays the source of truth.
abstract final class BookingRules {
  /// `lock_seats` is called with this lifetime.
  static const seatLockTtl = Duration(minutes: 5);

  /// Cancelling and modifying close this long before departure.
  static const changeCutoff = Duration(hours: 1);

  static const maxSeatsPerBooking = 6;

  static double total({required double pricePerSeat, required int seats}) => pricePerSeat * seats;

  static bool canStillChange({required DateTime departure, required DateTime now}) =>
      !now.isAfter(departure.subtract(changeCutoff));

  /// Two journeys on one bus clash only when their stop ranges overlap, so a
  /// seat freed at Homs can be sold again from Homs onwards.
  static bool segmentsOverlap(int fromA, int toA, int fromB, int toB) => fromA < toB && fromB < toA;
}
