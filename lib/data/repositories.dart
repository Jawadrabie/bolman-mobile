import 'dart:typed_data';

import '../core/driver_trip_utils.dart';
import '../core/trip_segment.dart';
import 'models.dart';

/// Contracts between the cubits and whatever serves the data.
///
/// `Supabase*Repository` talks to the real backend and `Demo*Repository` runs in
/// memory. The choice is made once, in `lib/app/di/app_dependencies.dart`.
abstract interface class AuthRepository {
  /// Returns the signed-in profile, or null when there is no usable session.
  Future<Profile?> restoreSession();
  Future<void> login(String email, String password);
  Future<void> registerPassenger({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  });
  Future<void> reset(String email);
  Future<void> logout();
  Future<Profile?> profile();
  Future<Profile> updateProfile({required String fullName, String? phone});
  Future<Profile> uploadAvatar({required Uint8List bytes, required String fileExtension});
  Future<Profile> removeAvatar();
  Future<void> changePassword({required String currentPassword, required String newPassword});
  Future<void> sendPasswordResetCode(String email);
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });
}

abstract interface class CityRepository {
  Future<List<City>> cities();
}

abstract class TripRepository {
  Future<List<Trip>> search(String from, String to, DateTime date);
  Future<List<Trip>> offers();
  Future<List<Trip>> upcoming({int limit = 50});
  Future<List<TripStop>> stops(String tripId);

  /// Fills the segment of trips that were loaded without the search RPC.
  Future<Trip> ensureSegment(Trip trip) async =>
      trip.hasSegment ? trip : resolveTripSegment(trip, await stops(trip.id));
}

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

abstract interface class WalletRepository {
  Future<Wallet?> wallet();
  Future<List<WalletTx>> txs(String walletId);
}

abstract interface class NotificationRepository {
  Future<List<NotificationItem>> list();
  Future<void> read(String id);
}

abstract class DriverRepository {
  Future<List<Trip>> trips();
  Future<List<Trip>> pastTrips({DateTime? from, DateTime? to});
  Future<List<DriverManifestRow>> manifest(String tripId);
  Future<void> completeTrip(String tripId);
  Future<ScanResult> scan(String token, {String? expectedTripId});

  Future<Trip?> currentTrip() async => pickDriverCurrentTrip(await trips());
}
