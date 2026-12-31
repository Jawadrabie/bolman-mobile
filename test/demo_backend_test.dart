import 'package:bolman_mobile/core/config.dart';
import 'package:bolman_mobile/data/models.dart';
import 'package:bolman_mobile/data/repositories.dart';
import 'package:bolman_mobile/demo/demo_mode.dart';
import 'package:bolman_mobile/demo/demo_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Runs the app's real repositories against the in-app backend.
void main() {
  final passengers = [PassengerDraft(fullName: 'Test Passenger', nationalId: '00000012345')];

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://demo.invalid',
      anonKey: 'demo',
      httpClient: DemoServer(latency: Duration.zero),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
      debug: false,
    );
  });

  tearDown(() => Supabase.instance.dispose());

  Future<void> signIn(String email) => AuthRepo().login(email, demoPassword);

  Future<Trip> bookableTrip() async {
    final trips = await TripsRepo().upcoming();
    return TripsRepo().ensureSegment(trips.last);
  }

  Future<List<SeatStatus>> seats(Trip trip) => SeatsRepo().status(trip.id, trip.fromStopId!, trip.toStopId!);

  Future<String> book(Trip trip, String seatId) => BookingRepo().confirmWallet(
        trip: trip,
        from: trip.fromStopId!,
        to: trip.toStopId!,
        seats: [seatId],
        passengers: passengers,
        ticketMode: 'individual',
      );

  test('rejects a wrong password', () async {
    await expectLater(AuthRepo().login(demoPassengerEmail, 'wrong'), throwsA(isA<AuthException>()));
    expect(sb.auth.currentUser, isNull);
  });

  test('upcoming trips, offers and stops come soonest first', () async {
    await signIn(demoPassengerEmail);
    // The raw row order matters: the server applies the limit before the app sorts.
    final soonest = (await sb.from('trips').select('id').eq('status', 'scheduled').order('departure_datetime', ascending: true).limit(1).single())['id'];
    final trips = await TripsRepo().upcoming(limit: 1);
    expect(trips.single.id, soonest);

    final stops = await TripsRepo().stops(soonest);
    expect(stops.map((s) => s.order), [for (var i = 1; i <= stops.length; i++) i]);
  });

  test('search finds the trips shown on the home screen', () async {
    await signIn(demoPassengerEmail);
    final trip = await bookableTrip();
    final found = await TripsRepo().search(trip.originCityId!, trip.destinationCityId!, trip.departure);
    expect(found.map((t) => t.id), contains(trip.id));
  });

  test('booking takes the price from the wallet, holds the seat and issues a ticket', () async {
    await signIn(demoPassengerEmail);
    final trip = await bookableTrip();
    final seat = (await seats(trip)).firstWhere((s) => s.available);
    final before = (await WalletRepo().wallet())!.balance;

    final id = await book(trip, seat.id);

    expect((await WalletRepo().wallet())!.balance, before - trip.finalPrice);
    expect((await seats(trip)).firstWhere((s) => s.id == seat.id).status, 'reserved');
    expect(await BookingRepo().tickets(id), hasLength(1));
    await expectLater(book(trip, seat.id), throwsA(isA<PostgrestException>()));
  });

  test('cancelling refunds the wallet and frees the seat', () async {
    await signIn(demoPassengerEmail);
    final trip = await bookableTrip();
    final seat = (await seats(trip)).firstWhere((s) => s.available);
    final before = (await WalletRepo().wallet())!.balance;
    final id = await book(trip, seat.id);

    await BookingRepo().cancel(id);

    expect((await WalletRepo().wallet())!.balance, before);
    expect((await seats(trip)).firstWhere((s) => s.id == seat.id).available, isTrue);
  });

  test('a locked seat stays selectable only for the passenger who locked it', () async {
    await signIn(demoPassengerEmail);
    final trip = await bookableTrip();
    final seat = (await seats(trip)).firstWhere((s) => s.available);
    await SeatsRepo().lock(trip.id, trip.fromStopId!, trip.toStopId!, [seat.id]);
    expect((await seats(trip)).firstWhere((s) => s.id == seat.id).selectable, isTrue);

    await AuthRepo().registerPassenger(fullName: 'New User', phone: '0900099999', email: 'new@demo.app', password: 'secret123');
    expect((await seats(trip)).firstWhere((s) => s.id == seat.id).selectable, isFalse);
  });

  test('a pending booking can be paid once and then has tickets', () async {
    await signIn(demoPassengerEmail);
    final pending = (await BookingRepo().mine()).firstWhere((b) => b.status == 'pending');
    await BookingRepo().payPending(pending.id);
    final details = await BookingRepo().details(pending.id);
    expect(details.status, 'confirmed');
    expect(details.tickets, isNotEmpty);
    expect(details.seats, hasLength(pending.count));
    await expectLater(BookingRepo().payPending(pending.id), throwsA(isA<PostgrestException>()));
  });

  test('each user sees only their own notifications', () async {
    await signIn(demoPassengerEmail);
    final mine = (await NotificationsRepo().list()).map((n) => n.id).toSet();
    await signIn(demoDriverEmail);
    final driver = (await NotificationsRepo().list()).map((n) => n.id).toSet();
    expect(mine, isNotEmpty);
    expect(driver, isNotEmpty);
    expect(mine.intersection(driver), isEmpty);
  });

  test('the driver boards a ticket once, and only on the expected trip', () async {
    await signIn(demoDriverEmail);
    final repo = DriverRepo();
    final trips = await repo.trips();
    expect(trips.where((t) => t.status == 'active'), hasLength(1));
    final current = (await repo.currentTrip())!;
    final booking = (await repo.manifest(current.id)).firstWhere((r) => r.ticketStatus == 'issued').bookingId;
    final ticket = (await BookingRepo().tickets(booking)).firstWhere((t) => t.status == 'issued');

    final other = trips.firstWhere((t) => t.id != current.id);
    expect((await repo.scan(ticket.qr, expectedTripId: other.id)).valid, isFalse);
    expect((await repo.scan(ticket.qr, expectedTripId: current.id)).valid, isTrue);
    expect((await repo.scan(ticket.qr)).scanResult, 'already_boarded');
  });
}
