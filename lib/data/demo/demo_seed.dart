import '../../features/auth/domain/profile.dart';
import '../../features/booking/domain/booking.dart';
import '../../features/booking/domain/booking_rules.dart';
import '../../features/search/domain/trip.dart';
import 'demo_records.dart';
import 'demo_store.dart';

abstract final class DemoAccounts {
  static const passengerEmail = 'passenger@demo.bolman';
  static const driverEmail = 'driver@demo.bolman';
  static const password = 'demo1234';
}

const _passengerId = 'demo-passenger';
const _driverId = 'demo-driver';
const _otherDriverId = 'demo-other-driver';

const _cities = {
  'damascus': 'دمشق',
  'aleppo': 'حلب',
  'homs': 'حمص',
  'hama': 'حماة',
  'latakia': 'اللاذقية',
  'tartus': 'طرطوس',
  'deir-ez-zor': 'دير الزور',
  'daraa': 'درعا',
};

/// Stops in travel order, with hours from departure.
typedef _Route = ({List<String> cities, List<int> hours, double price, String company, String driver});

const List<_Route> _routes = [
  (
    cities: ['aleppo', 'homs', 'damascus'],
    hours: [0, 3, 5],
    price: 60000,
    company: 'الشام للنقل',
    driver: _driverId
  ),
  (
    cities: ['damascus', 'homs', 'aleppo'],
    hours: [0, 2, 5],
    price: 60000,
    company: 'الشام للنقل',
    driver: _driverId
  ),
  (
    cities: ['damascus', 'tartus', 'latakia'],
    hours: [0, 3, 4],
    price: 50000,
    company: 'الساحل',
    driver: _otherDriverId
  ),
  (
    cities: ['homs', 'hama', 'aleppo'],
    hours: [0, 1, 3],
    price: 35000,
    company: 'العاصي',
    driver: _otherDriverId
  ),
  (
    cities: ['damascus', 'deir-ez-zor'],
    hours: [0, 6],
    price: 80000,
    company: 'الفرات',
    driver: _otherDriverId
  ),
];

const _days = 6;

/// Every date is relative to the store clock, so the demo never goes stale.
void seedDemoStore(DemoStore store) {
  store.cities.addAll([for (final c in _cities.entries) City(id: c.key, name: c.value)]);
  _seedUsers(store);

  final now = store.now();
  final hour = DateTime(now.year, now.month, now.day, now.hour);
  for (var day = 0; day < _days; day++) {
    for (var i = 0; i < _routes.length; i++) {
      final departure = day == 0
          // The first trip leaves inside the one-hour change cutoff on purpose.
          ? (i == 0 ? now.add(const Duration(minutes: 45)) : hour.add(Duration(hours: 2 + 2 * i)))
          : DateTime(now.year, now.month, now.day + day, 7 + 2 * i);
      store.trips.add(_trip(store, 'trip-$day-$i', _routes[i], departure, offer: (day + i) % 5 == 2));
    }
  }
  final active =
      _trip(store, 'trip-active', _routes[1], now.subtract(const Duration(minutes: 30)), status: 'active');
  final past =
      _trip(store, 'trip-past', _routes[0], now.subtract(const Duration(days: 4)), status: 'completed');
  store.trips.addAll([active, past]);

  _seedPassengerBookings(store, past);
  _seedOtherPassengers(store, active);
}

void _seedUsers(DemoStore store) {
  store.users[DemoAccounts.passengerEmail] = DemoUser(
    profile: Profile(
      id: _passengerId,
      fullName: 'راكب تجريبي',
      role: 'passenger',
      status: 'active',
      email: DemoAccounts.passengerEmail,
      phone: '0900000001',
    ),
    password: DemoAccounts.password,
    walletId: 'demo-wallet',
    balance: 250000,
  );
  store.users[DemoAccounts.driverEmail] = DemoUser(
    profile: Profile(
      id: _driverId,
      fullName: 'سائق تجريبي',
      role: 'driver',
      status: 'active',
      email: DemoAccounts.driverEmail,
      phone: '0900000002',
    ),
    password: DemoAccounts.password,
  );
}

DemoTrip _trip(DemoStore store, String id, _Route r, DateTime departure,
    {String status = 'scheduled', bool offer = false}) {
  final stops = [
    for (var i = 0; i < r.cities.length; i++)
      TripStop(
        id: '$id-stop-$i',
        tripId: id,
        stopType: 'city',
        name: _cities[r.cities[i]]!,
        cityId: r.cities[i],
        order: i + 1,
        arrival: i == 0 ? null : departure.add(Duration(hours: r.hours[i])),
        departure: i == r.cities.length - 1 ? null : departure.add(Duration(hours: r.hours[i])),
        boarding: i < r.cities.length - 1,
        dropoff: i > 0,
      ),
  ];
  return DemoTrip(
    stops: stops,
    driverUserId: r.driver,
    status: status,
    text: store.text,
    trip: Trip(
      id: id,
      companyId: 'company-${r.company}',
      busId: 'bus-$id',
      status: status,
      companyName: r.company,
      originName: stops.first.name,
      destinationName: stops.last.name,
      driverId: r.driver,
      busNumber: '${100 + id.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) % 900)}',
      originCityId: r.cities.first,
      destinationCityId: r.cities.last,
      offerTitle: offer ? 'عرض خاص' : null,
      departure: departure,
      arrival: departure.add(Duration(hours: r.hours.last)),
      price: r.price,
      offerPrice: offer ? r.price * .8 : null,
      isOffer: offer,
    ),
  );
}

DemoBooking _book(
  DemoStore store,
  DemoTrip trip,
  String userId,
  List<int> seats, {
  String mode = 'group',
  List<String>? names,
}) {
  final passengers = [
    for (var i = 0; i < seats.length; i++)
      PassengerDraft(
        fullName: names?[i] ?? 'راكب تجريبي',
        nationalId: '${10000000000 + seats[i]}',
        phone: '0900000${100 + seats[i]}',
      ),
  ];
  final booking = DemoBooking(
    id: store.newId(),
    userId: userId,
    trip: trip,
    from: trip.stops.first.id,
    to: trip.stops.last.id,
    ticketMode: mode,
    passengers: store.toPassengers(passengers),
    seatIds: [for (final n in seats) DemoStore.seatId(trip.trip.id, n)],
    total: BookingRules.total(pricePerSeat: trip.trip.finalPrice, seats: seats.length),
    createdAt: store.now().subtract(const Duration(days: 5)),
  );
  store.issueTickets(booking);
  store.bookings.add(booking);
  return booking;
}

void _seedPassengerBookings(DemoStore store, DemoTrip past) {
  _book(store, store.tripById('trip-0-0'), _passengerId, [9]);
  _book(store, store.tripById('trip-2-0'), _passengerId, [11, 12],
      mode: 'individual', names: ['سامر', 'هالة']);
  _book(store, store.tripById('trip-3-1'), _passengerId, [5])
    ..status = 'pending'
    ..paymentStatus = 'pending'
    ..seatIds = []
    ..tickets = [];
  _book(store, past, _passengerId, [3]).status = 'completed';
}

void _seedOtherPassengers(DemoStore store, DemoTrip active) {
  const taken = [1, 2, 6, 14, 15, 23, 24, 31];
  for (final t in store.trips.where((t) => t.status == 'scheduled')) {
    _book(store, t, DemoStore.otherPassengerId, taken, names: List.filled(taken.length, 'راكب'));
  }
  // The active trip has one used ticket and several that can still be scanned.
  final used = _book(store, active, DemoStore.otherPassengerId, [1], names: ['ليلى']);
  store.board(used, 0);
  _book(store, active, DemoStore.otherPassengerId, [2, 3], mode: 'individual', names: ['كريم', 'نور']);
  _book(store, active, DemoStore.otherPassengerId, [5, 6], names: ['ماهر', 'رنا']);
}

enum DemoScanSample { valid, used, otherTrip }

/// Finds a real ticket in the store for each scan outcome the driver can demo.
String? sampleTicketToken(DemoStore store, DemoScanSample kind) {
  for (final b in store.bookings) {
    final onActiveTrip = b.trip.trip.id == 'trip-active';
    for (final t in b.tickets) {
      final matches = switch (kind) {
        DemoScanSample.valid => onActiveTrip && t.status == 'issued',
        DemoScanSample.used => onActiveTrip && t.status == 'boarded',
        DemoScanSample.otherTrip => b.trip.driverUserId == _otherDriverId && t.status == 'issued',
      };
      if (matches) return t.qr;
    }
  }
  return null;
}
