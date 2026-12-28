import 'package:bloc_test/bloc_test.dart';
import 'package:bolman_mobile/core/app_failure.dart';
import 'package:bolman_mobile/data/demo/demo_store.dart';
import 'package:bolman_mobile/features/booking/domain/booking.dart';
import 'package:bolman_mobile/features/booking/domain/booking_draft.dart';
import 'package:bolman_mobile/features/booking/domain/booking_rules.dart';
import 'package:bolman_mobile/features/booking/presentation/booking_cubit.dart';
import 'package:bolman_mobile/features/booking/presentation/seat_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  late TestBackend backend;
  const trip = 'trip-1-0', from = 'trip-1-0-stop-0', to = 'trip-1-0-stop-2';
  String seat(int n) => DemoStore.seatId(trip, n);

  setUp(() => backend = TestBackend());

  SeatCubit seatCubit() => SeatCubit(backend.deps.seats, now: () => backend.now);

  Future<void> choose(SeatCubit cubit, List<int> numbers) async {
    await cubit.load(trip, from, to);
    for (final n in numbers) {
      cubit.toggle(cubit.state.seats.firstWhere((s) => s.number == n));
    }
  }

  blocTest<SeatCubit, SeatState>(
    'holding seats records when the hold ends',
    build: seatCubit,
    act: (c) async {
      await choose(c, [10]);
      expect(await c.lock(trip, from, to), isTrue);
    },
    verify: (c) {
      expect(c.state.heldUntil, backend.now.add(BookingRules.seatLockTtl));
      expect(c.state.selectedSeats.single.number, 10);
    },
  );

  test('going back and continuing keeps the hold; changing seats asks for a new one', () async {
    final cubit = seatCubit();
    await choose(cubit, [10]);
    await cubit.lock(trip, from, to);
    final firstHold = cubit.state.heldUntil;
    backend.now = backend.now.add(const Duration(minutes: 2));
    expect(await cubit.lock(trip, from, to), isTrue);
    expect(cubit.state.heldUntil, firstHold);

    cubit.toggle(cubit.state.seats.firstWhere((s) => s.number == 11));
    expect(cubit.state.heldUntil, isNull);
    expect(await cubit.lock(trip, from, to), isTrue);
    expect(cubit.state.heldUntil, backend.now.add(BookingRules.seatLockTtl));
  });

  blocTest<SeatCubit, SeatState>(
    'when another passenger is faster, the map refreshes and the free seat stays selected',
    build: seatCubit,
    act: (c) async {
      await choose(c, [DemoStore.contestedSeat, 10]);
      expect(await c.lock(trip, from, to), isFalse);
    },
    verify: (c) {
      expect(c.state.lockFailure, AppFailure.seatUnavailable);
      expect(c.state.error, isNull);
      expect(c.state.selected, {seat(10)});
      expect(c.state.seats.firstWhere((s) => s.number == DemoStore.contestedSeat).status, 'locked');
    },
  );

  blocTest<SeatCubit, SeatState>(
    'at most six seats can be chosen, and taken seats cannot',
    build: seatCubit,
    act: (c) => choose(c, [1, 10, 11, 12, 13, 16, 17, 18]),
    verify: (c) => expect(c.state.selected, {
      for (final n in [10, 11, 12, 13, 16, 17]) seat(n)
    }),
  );

  group('payment', () {
    Future<BookingDraft> draft(List<int> seats) async {
      final cubit = seatCubit();
      await choose(cubit, seats);
      await cubit.lock(trip, from, to);
      return BookingDraft(
        trip: backend.store.tripById(trip).view(),
        from: from,
        to: to,
        seats: cubit.state.selectedSeats,
        passengers: [for (final s in seats) PassengerDraft(fullName: 'P$s', nationalId: '$s')],
        mode: 'group',
        heldUntil: cubit.state.heldUntil!,
      );
    }

    test('a double tap pays once', () async {
      final d = await draft([10]);
      final cubit = BookingCubit(backend.deps.bookings);
      await Future.wait([cubit.confirm(d), cubit.confirm(d)]);
      await cubit.confirm(d);
      expect(cubit.state.bookingId, isNotNull);
      expect(backend.store.signedIn!.balance, 190000);
    });

    test('an expired hold is reported as such', () async {
      final d = await draft([10]);
      backend.now = d.heldUntil;
      final cubit = BookingCubit(backend.deps.bookings);
      await cubit.confirm(d);
      expect(cubit.state.error, AppFailure.seatLockExpired);
      expect(backend.store.signedIn!.balance, 250000);
    });

    test('insufficient balance is reported', () async {
      final cubit = BookingCubit(backend.deps.bookings);
      await cubit.confirm(await draft([10, 11, 12, 13, 16]));
      expect(cubit.state.error, AppFailure.insufficientBalance);
    });

    test('a lost connection is not reported as a failed payment', () async {
      final d = await draft([10]);
      backend.goOffline();
      final cubit = BookingCubit(backend.deps.bookings);
      await cubit.confirm(d);
      expect(cubit.state.error, AppFailure.paymentUnconfirmed);
    });
  });
}
