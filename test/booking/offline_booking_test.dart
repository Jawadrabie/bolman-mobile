import 'package:bolman_mobile/core/app_failure.dart';
import 'package:bolman_mobile/features/booking/domain/booking.dart';
import 'package:bolman_mobile/features/booking/presentation/booking_details_cubit.dart';
import 'package:bolman_mobile/features/booking/presentation/bookings_cubit.dart';
import 'package:bolman_mobile/features/tickets/domain/boarding_tickets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes.dart';

void main() {
  late TestBackend backend;
  late RecordingBoardingPass boardingPass;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    boardingPass = RecordingBoardingPass();
    backend = TestBackend(boardingPass: boardingPass);
  });

  BookingsCubit list() => BookingsCubit(backend.deps.bookings, backend.deps.bookingCache);
  BookingDetailsCubit details() =>
      BookingDetailsCubit(backend.deps.bookings, backend.deps.bookingCache, boardingPass);
  String bookingOn(String trip) => backend.store.bookings
      .firstWhere((b) => b.trip.trip.id == trip && b.userId == backend.store.signedIn!.profile.id)
      .id;

  test('upcoming bookings are shown offline with the time they were saved', () async {
    final savedAt = backend.now;
    await list().load();
    backend
      ..now = backend.now.add(const Duration(minutes: 10))
      ..goOffline();
    final offline = list();
    await offline.load();

    expect(offline.state.error, isNull);
    expect(offline.state.savedAt, savedAt);
    // The completed trip is not worth keeping.
    expect(offline.state.items.map((b) => b.trip!.id), {'trip-0-0', 'trip-2-0', 'trip-3-1'});

    backend.goOnline();
    await offline.load();
    expect(offline.state.savedAt, isNull);
  });

  test('without a saved copy, being offline is an error', () async {
    backend.goOffline();
    final cubit = list();
    await cubit.load();
    expect(cubit.state.error, AppFailure.network);
  });

  test('a ticket opened once can be opened offline with the same QR code', () async {
    final id = bookingOn('trip-2-0');
    final online = details();
    await online.load(id);
    final before = online.state.details!;
    backend.goOffline();
    final offline = details();
    await offline.load(id);
    final after = offline.state.details!;

    expect(offline.state.savedAt, isNotNull);
    expect(after.tickets.map((t) => (t.qr, t.code, t.passengerName)),
        before.tickets.map((t) => (t.qr, t.code, t.passengerName)));
    expect(after.trip!.departure, before.trip!.departure);
    expect(after.seatNumbers, before.seatNumbers);
  });

  test('national IDs and phone numbers are never written to the phone', () async {
    final id = bookingOn('trip-2-0');
    final cubit = details();
    await cubit.load(id);
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getKeys().map(prefs.getString).join();
    expect(stored, contains(cubit.state.details!.tickets.first.qr));
    for (final p in cubit.state.details!.passengers) {
      expect(stored, isNot(contains(p.nationalId)));
      expect(stored, isNot(contains(p.phone!)));
    }
  });

  test('cancelling refunds, removes the saved copy and updates the boarding pass', () async {
    final id = bookingOn('trip-2-0');
    final cubit = details();
    await cubit.load(id);
    expect(isBoardable(boardingPass.synced.last, backend.now), isTrue);
    expect(await cubit.cancel(id), isTrue);
    expect(cubit.state.done, BookingAction.cancelled);
    expect(isBoardable(boardingPass.synced.last, backend.now), isFalse);
    expect(await backend.deps.bookingCache.readDetails(id), isNull);
  });

  test('a rejected cancellation keeps the booking on screen', () async {
    final id = bookingOn('trip-0-0');
    final cubit = details();
    await cubit.load(id);
    expect(await cubit.cancel(id), isFalse);
    expect(cubit.state.error, AppFailure.cutoffPassed);
    expect(cubit.state.details!.status, 'confirmed');
  });

  test('individual tickets carry their own seat, group tickets all seats', () async {
    final booking = await backend.deps.bookings.details(bookingOn('trip-2-0'));
    expect(booking.tickets.map((t) => seatsOfTicket(booking, t)), [
      [11],
      [12],
    ]);
    final BookingDetails group = await backend.deps.bookings.details(bookingOn('trip-0-0'));
    expect(seatsOfTicket(group, group.tickets.single), [9]);
  });
}
