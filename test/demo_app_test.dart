import 'package:bolman_mobile/app/di/app_dependencies.dart';
import 'package:bolman_mobile/app/missing_config_app.dart';
import 'package:bolman_mobile/core/app_failure.dart';
import 'package:bolman_mobile/data/demo/demo_network.dart';
import 'package:bolman_mobile/data/demo/demo_seed.dart';
import 'package:bolman_mobile/data/demo/demo_store.dart';
import 'package:bolman_mobile/features/auth/presentation/auth_cubit.dart';
import 'package:bolman_mobile/features/booking/domain/booking.dart';
import 'package:bolman_mobile/features/booking/domain/booking_draft.dart';
import 'package:bolman_mobile/features/booking/presentation/booking_cubit.dart';
import 'package:bolman_mobile/features/booking/presentation/seat_cubit.dart';
import 'package:bolman_mobile/features/search/presentation/search_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDependencies deps;

  setUp(() => deps = AppDependencies.demo(
        store: DemoStore(clock: () => DateTime(2026, 5, 10, 9)),
        network: DemoNetwork(normalLatency: Duration.zero, slowLatency: Duration.zero),
      ));

  test('log in, search, choose a seat, pay and get a ticket through the cubits', () async {
    final auth = AuthCubit(deps.auth, deps.push);
    await auth.login(DemoAccounts.passengerEmail, DemoAccounts.password);
    expect(auth.state.isPassenger, isTrue);

    final search = SearchCubit(deps.cities, deps.trips);
    await search.search('aleppo', 'damascus', DateTime(2026, 5, 11));
    final trip = search.state.results.single;

    final seats = SeatCubit(deps.seats);
    await seats.load(trip.id, trip.fromStopId!, trip.toStopId!);
    seats.toggle(seats.state.seats.firstWhere((s) => s.number == 10));
    expect(await seats.lock(trip.id, trip.fromStopId!, trip.toStopId!), isTrue);

    final booking = BookingCubit(deps.bookings);
    await booking.confirm(BookingDraft(
      trip: trip,
      from: trip.fromStopId!,
      to: trip.toStopId!,
      seats: seats.state.selectedSeats,
      passengers: [PassengerDraft(fullName: 'Test', nationalId: '1')],
      mode: 'group',
      heldUntil: seats.state.heldUntil!,
    ));
    expect(booking.state.error, isNull);
    expect(await deps.bookings.tickets(booking.state.bookingId!), hasLength(1));
  });

  test('a failed login reports an error and stays signed out', () async {
    final auth = AuthCubit(deps.auth, deps.push);
    await auth.login(DemoAccounts.passengerEmail, 'wrong');
    expect(auth.state.authed, isFalse);
    expect(auth.state.loading, isFalse);
    expect(auth.state.error, AppFailure.invalidCredentials);
  });

  test('offline mode fails requests and recovers when it is switched back', () async {
    deps.demo!.network.mode.value = DemoNetworkMode.offline;
    final search = SearchCubit(deps.cities, deps.trips);
    await search.init();
    expect(search.state.error, AppFailure.network);
    deps.demo!.network.mode.value = DemoNetworkMode.normal;
    await search.init();
    expect(search.state.error, isNull);
    expect(search.state.upcoming, hasLength(30));
  });

  testWidgets('without keys the app explains how to start demo mode', (tester) async {
    await tester.pumpWidget(const MissingConfigApp());
    expect(find.text(MissingConfigApp.demoCommand), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
