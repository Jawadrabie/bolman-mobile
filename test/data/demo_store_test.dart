import 'package:bolman_mobile/data/demo/demo_records.dart';
import 'package:bolman_mobile/data/demo/demo_seed.dart';
import 'package:bolman_mobile/data/demo/demo_store.dart';
import 'package:bolman_mobile/features/booking/domain/booking.dart';
import 'package:bolman_mobile/features/booking/domain/booking_rules.dart';
import 'package:bolman_mobile/features/booking/domain/seat_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late DemoStore store;
  late DemoTrip trip;

  Matcher failsWith(String text) => throwsA(isA<Exception>().having((e) => '$e', 'message', contains(text)));
  DemoUser passenger() => store.users[DemoAccounts.passengerEmail]!;
  DemoUser driver() => store.users[DemoAccounts.driverEmail]!;
  String seat(int n) => DemoStore.seatId(trip.trip.id, n);
  void lock(List<int> seats, {String? from, String? to}) => store.lockSeats(
      trip.trip.id, from ?? trip.stops.first.id, to ?? trip.stops.last.id, seats.map(seat).toList());
  String confirm(List<int> seats, {String mode = 'group'}) => store.confirmBooking(
        tripId: trip.trip.id,
        from: trip.stops.first.id,
        to: trip.stops.last.id,
        seatIds: seats.map(seat).toList(),
        passengers: [for (final n in seats) PassengerDraft(fullName: 'P$n', nationalId: '$n')],
        ticketMode: mode,
      );
  SeatStatus status(int n, {String? from, String? to}) => store
      .seatStatus(trip.trip.id, from ?? trip.stops.first.id, to ?? trip.stops.last.id)
      .firstWhere((s) => s.number == n);

  setUp(() {
    now = DateTime(2026, 5, 10, 9);
    store = DemoStore(clock: () => now);
    store.signedIn = passenger();
    trip = store.tripById('trip-1-0');
  });

  test('the seed has 30 upcoming trips, all after the current time', () {
    final scheduled = store.trips.where((t) => t.status == 'scheduled').toList();
    expect(scheduled, hasLength(30));
    expect(scheduled.every((t) => t.trip.departure.isAfter(now)), isTrue);
  });

  group('seat lock', () {
    test('holds the seat for its owner and hides it from others', () {
      lock([10]);
      expect(status(10).isOwnLock, isTrue);
      store.signedIn = driver();
      expect(status(10).status, 'locked');
      expect(status(10).selectable, isFalse);
    });

    test('expires after its lifetime, and paying then fails without a charge', () {
      lock([10]);
      now = now.add(BookingRules.seatLockTtl);
      expect(() => confirm([10]), failsWith('Valid seat locks are required'));
      expect(status(10).status, 'available');
      expect(passenger().balance, 250000);
    });

    test('fails when another passenger takes the seat first', () {
      expect(status(DemoStore.contestedSeat).status, 'available');
      expect(() => lock([DemoStore.contestedSeat, 10]), failsWith('is not available'));
      expect(status(DemoStore.contestedSeat).status, 'locked');
      expect(status(10).status, 'available', reason: 'the whole selection must be rejected');
    });

    test('a seat sold up to Homs can be sold again from Homs', () {
      final homs = trip.stops[1].id;
      lock([10], to: homs);
      expect(status(10, from: homs).status, 'available');
      expect(status(10).isOwnLock, isTrue);
    });
  });

  group('payment and refund', () {
    test('charges the wallet and issues one ticket per passenger', () {
      lock([10, 16]);
      final booking = store.ownBooking(confirm([10, 16], mode: 'individual'));
      expect(booking.total, 120000);
      expect(passenger().balance, 130000);
      expect(booking.tickets.map((t) => t.qr).toSet(), hasLength(2));
      expect(status(10).status, 'reserved');
    });

    test('insufficient balance leaves no booking and no charge', () {
      final before = store.bookings.length;
      lock([10, 11, 12, 13, 16]);
      expect(() => confirm([10, 11, 12, 13, 16]), failsWith('Insufficient wallet balance'));
      expect(store.bookings, hasLength(before));
      expect(passenger().balance, 250000);
    });

    test('paying twice for the same lock is rejected', () {
      lock([10]);
      confirm([10]);
      expect(() => confirm([10]), failsWith('Valid seat locks are required'));
      expect(passenger().balance, 190000);
    });

    test('cancelling refunds once, frees the seat and voids the ticket', () {
      lock([10]);
      final id = confirm([10]);
      store.cancelBooking(id);
      expect(passenger().balance, 250000);
      expect(status(10).status, 'available');
      expect(store.ownBooking(id).tickets.single.status, 'cancelled');
      expect(() => store.cancelBooking(id), failsWith('cannot be cancelled'));
      expect(passenger().balance, 250000);
    });

    test('cancelling inside the last hour is rejected', () {
      final late = store.bookings
          .firstWhere((b) => b.trip.trip.id == 'trip-0-0' && b.userId == passenger().profile.id);
      expect(() => store.cancelBooking(late.id), failsWith('cutoff'));
      expect(late.status, 'confirmed');
    });

    test('modifying to fewer seats refunds the difference', () {
      lock([10, 16]);
      final id = confirm([10, 16]);
      store.modifyBooking(
        id: id,
        from: trip.stops.first.id,
        to: trip.stops.last.id,
        seatIds: [seat(10)],
        passengers: [PassengerDraft(fullName: 'P', nationalId: '1')],
        ticketMode: 'group',
      );
      expect(passenger().balance, 190000);
      expect(status(16).status, 'available');
    });

    test('a pending booking gets seats and tickets when it is paid', () {
      final pending = store.bookings.firstWhere((b) => b.status == 'pending');
      store.payPending(pending.id);
      expect(pending.status, 'confirmed');
      expect(pending.seatIds, hasLength(1));
      expect(pending.tickets, hasLength(1));
      expect(passenger().balance, 190000);
    });
  });

  group('ticket scan', () {
    setUp(() => store.signedIn = driver());
    String token(DemoScanSample s) => sampleTicketToken(store, s)!;

    test('a valid ticket boards once, then reports already used', () {
      final code = token(DemoScanSample.valid);
      expect(store.scan(code, expectedTripId: 'trip-active').scanResult, 'valid');
      expect(store.scan(code, expectedTripId: 'trip-active').scanResult, 'already_boarded');
    });

    test('a used ticket is rejected', () {
      expect(store.scan(token(DemoScanSample.used)).scanResult, 'already_boarded');
    });

    test('a ticket for another trip is rejected and stays unused', () {
      final code = token(DemoScanSample.otherTrip);
      expect(store.scan(code).scanResult, 'invalid');
      expect(store.bookings.expand((b) => b.tickets).firstWhere((t) => t.qr == code).status, 'issued');
    });

    test('an unknown code is rejected', () => expect(store.scan('nope').scanResult, 'invalid'));

    test('passengers cannot scan', () {
      store.signedIn = passenger();
      expect(() => store.scan('x'), failsWith('not an active driver'));
    });
  });
}
