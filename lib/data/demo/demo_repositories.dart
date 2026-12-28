import 'dart:typed_data';

import '../../core/driver_trip_utils.dart';
import '../../core/push_service.dart';
import '../models.dart';
import '../repositories.dart';
import 'demo_network.dart';
import 'demo_records.dart';
import 'demo_store.dart';

/// The recovery code demo mode accepts, since no email is sent.
const demoResetCode = '000000';

class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Future<Profile?> restoreSession() => profile();

  @override
  Future<Profile?> profile() => _network.run(() => _store.signedIn?.profile);

  @override
  Future<void> login(String email, String password) => _network.run(() {
        final user = _store.users[email.trim().toLowerCase()];
        if (user == null || user.password != password) throw Exception('Invalid login credentials');
        _store.signedIn = user;
      });

  @override
  Future<void> registerPassenger({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) =>
      _network.run(() {
        final key = email.trim().toLowerCase();
        if (_store.users.containsKey(key)) throw Exception('User already registered');
        _store.signedIn = _store.users[key] = DemoUser(
          profile: Profile(
            id: _store.newId(),
            fullName: fullName.trim(),
            role: 'passenger',
            status: 'active',
            email: key,
            phone: phone.trim(),
          ),
          password: password,
          walletId: _store.newId(),
        );
      });

  @override
  Future<void> logout() async => _store.signedIn = null;

  @override
  Future<Profile> updateProfile({required String fullName, String? phone}) => _network.run(() {
        final user = _store.requireUser();
        return user.profile = user.profile.copyWith(fullName: fullName.trim(), phone: phone?.trim());
      });

  @override
  Future<Profile> uploadAvatar({required Uint8List bytes, required String fileExtension}) =>
      _network.run(() => throw Exception('DEMO_UNSUPPORTED'));

  @override
  Future<Profile> removeAvatar() => _network.run(() {
        final user = _store.requireUser();
        return user.profile = user.profile.copyWith(clearAvatar: true);
      });

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) =>
      _network.run(() {
        final user = _store.requireUser();
        if (user.password != currentPassword) throw Exception('Invalid login credentials');
        user.password = newPassword;
      });

  @override
  Future<void> reset(String email) => sendPasswordResetCode(email);

  @override
  Future<void> sendPasswordResetCode(String email) => _network.run(() {});

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _network.run(() {
        final user = _store.users[email.trim().toLowerCase()];
        if (user == null || code.trim() != demoResetCode) throw Exception('INVALID_RESET_CODE');
        user.password = newPassword;
      });
}

class DemoCityRepository implements CityRepository {
  DemoCityRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Future<List<City>> cities() => _network.run(() => [..._store.cities]);
}

class DemoTripRepository extends TripRepository {
  DemoTripRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Future<List<Trip>> search(String from, String to, DateTime date) => _network.run(() {
        final found = <Trip>[];
        for (final t in _store.trips.where((t) => t.status == 'scheduled')) {
          final a = t.stops.where((s) => s.cityId == from && s.boarding).firstOrNull;
          final b = t.stops.where((s) => s.cityId == to && s.dropoff).firstOrNull;
          if (a == null || b == null || a.order >= b.order) continue;
          final leaves = a.departure!;
          final sameDay = leaves.year == date.year && leaves.month == date.month && leaves.day == date.day;
          if (sameDay && leaves.isAfter(_store.now())) found.add(t.view(from: a, to: b));
        }
        return found..sort((a, b) => a.departure.compareTo(b.departure));
      });

  List<Trip> _scheduled() => [
        for (final t in _store.trips)
          if (t.status == 'scheduled' && t.trip.departure.isAfter(_store.now())) t.view(),
      ]..sort((a, b) => a.departure.compareTo(b.departure));

  @override
  Future<List<Trip>> offers() => _network.run(() => _scheduled().where((t) => t.isOffer).toList());

  @override
  Future<List<Trip>> upcoming({int limit = 50}) => _network.run(() => _scheduled().take(limit).toList());

  @override
  Future<List<TripStop>> stops(String tripId) => _network.run(() => [..._store.tripById(tripId).stops]);
}

class DemoSeatRepository implements SeatRepository {
  DemoSeatRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Future<List<SeatStatus>> status(String trip, String from, String to) =>
      _network.run(() => _store.seatStatus(trip, from, to));

  @override
  Future<void> lock(String trip, String from, String to, List<String> seats) =>
      _network.run(() => _store.lockSeats(trip, from, to, seats));
}

class DemoBookingRepository implements BookingRepository {
  DemoBookingRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Future<String> confirmWallet({
    required Trip trip,
    required String from,
    required String to,
    required List<String> seats,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  }) =>
      _network.run(() => _store.confirmBooking(
            tripId: trip.id,
            from: from,
            to: to,
            seatIds: seats,
            passengers: passengers,
            ticketMode: ticketMode,
          ));

  @override
  Future<List<BookingSummary>> mine() => _network.run(() {
        final userId = _store.requireUser().profile.id;
        return [
          for (final b in _store.bookings.where((b) => b.userId == userId))
            BookingSummary(
              id: b.id,
              status: b.status,
              paymentStatus: b.paymentStatus,
              ticketMode: b.ticketMode,
              count: b.passengers.length,
              total: b.total,
              rating: b.rating,
              trip: b.trip.view(),
              createdAt: b.createdAt,
              fromStopId: b.from,
              toStopId: b.to,
            ),
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });

  @override
  Future<BookingDetails> details(String id) => _network.run(() {
        final b = _store.ownBooking(id);
        return BookingDetails(
          id: b.id,
          status: b.status,
          paymentStatus: b.paymentStatus,
          ticketMode: b.ticketMode,
          count: b.passengers.length,
          total: b.total,
          rating: b.rating,
          createdAt: b.createdAt,
          trip: b.trip.view(),
          fromStopId: b.from,
          toStopId: b.to,
          passengers: [...b.passengers],
          seats: [
            for (final s in b.seatIds)
              BookingSeat(id: '${b.id}-$s', busSeatId: s, seatNumber: DemoStore.seatNumber(s)),
          ],
          tickets: [...b.tickets],
          payments: [...b.payments],
        );
      });

  @override
  Future<void> cancel(String id) => _network.run(() => _store.cancelBooking(id));

  @override
  Future<void> payPending(String id) => _network.run(() => _store.payPending(id));

  @override
  Future<void> modify({
    required String bookingId,
    required String from,
    required String to,
    required List<String> seatIds,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  }) =>
      _network.run(() => _store.modifyBooking(
            id: bookingId,
            from: from,
            to: to,
            seatIds: seatIds,
            passengers: passengers,
            ticketMode: ticketMode,
          ));

  @override
  Future<void> rate(String id, int stars) => _network.run(() {
        final b = _store.ownBooking(id);
        if (b.status != 'completed') throw Exception('Only completed bookings can be rated');
        b.rating = stars;
      });

  @override
  Future<double?> companyAverageRating(String companyId) => _network.run(() {
        final ratings = [
          for (final b in _store.bookings)
            if (b.trip.trip.companyId == companyId && b.rating != null) b.rating!,
        ];
        return ratings.isEmpty ? null : ratings.reduce((a, b) => a + b) / ratings.length;
      });

  @override
  Future<List<Ticket>> tickets(String bookingId) =>
      _network.run(() => [..._store.ownBooking(bookingId).tickets]);
}

class DemoWalletRepository implements WalletRepository {
  DemoWalletRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Future<Wallet?> wallet() => _network.run(() {
        final user = _store.signedIn;
        final id = user?.walletId;
        return id == null ? null : Wallet(id: id, balance: user!.balance);
      });

  @override
  Future<List<WalletTx>> txs(String walletId) =>
      _network.run(() => [..._store.requireUser().transactions]);
}

class DemoNotificationRepository implements NotificationRepository {
  DemoNotificationRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Future<List<NotificationItem>> list() =>
      _network.run(() => [...?_store.signedIn?.notifications]);

  @override
  Future<void> read(String id) => _network.run(() {
        final items = _store.requireUser().notifications;
        final i = items.indexWhere((n) => n.id == id);
        if (i >= 0) items[i] = items[i].copyWith(read: true);
      });
}

class DemoDriverRepository extends DriverRepository {
  DemoDriverRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  List<Trip> _assigned(bool Function(Trip) where) {
    final id = _store.requireUser().profile.id;
    return [
      for (final t in _store.trips)
        if (t.driverUserId == id && where(t.view())) t.view(),
    ]..sort((a, b) => a.departure.compareTo(b.departure));
  }

  @override
  Future<List<Trip>> trips() => _network.run(() => _assigned(
      (t) => (t.status == 'scheduled' || t.status == 'active') && isDriverTripUpcoming(t)));

  @override
  Future<List<Trip>> pastTrips({DateTime? from, DateTime? to}) => _network.run(() => _assigned((t) =>
          t.status == 'completed' &&
          (from == null || !t.departure.isBefore(from)) &&
          (to == null || !t.departure.isAfter(to)))
      .reversed
      .toList());

  @override
  Future<List<DriverManifestRow>> manifest(String tripId) => _network.run(() => _store.manifest(tripId));

  @override
  Future<void> completeTrip(String tripId) => _network.run(() => _store.completeTrip(tripId));

  @override
  Future<ScanResult> scan(String token, {String? expectedTripId}) =>
      _network.run(() => _store.scan(token, expectedTripId: expectedTripId));
}

/// No Firebase in demo mode: the list refreshes, but no system alert is shown.
class DemoPushService extends PushService {
  DemoPushService(this._store);
  final DemoStore _store;

  @override
  Stream<void> get onNewNotification => _store.notificationChanges;

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<void> registerForCurrentUser() async {}
}
