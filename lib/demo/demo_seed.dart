import 'dart:math';

import 'demo_database.dart';
import 'demo_mode.dart';

const _cities = ['دمشق', 'حلب', 'حمص', 'حماة', 'اللاذقية', 'طرطوس', 'دير الزور', 'درعا'];
const _firstNames = ['أحمد', 'ليلى', 'عمر', 'سارة', 'خالد', 'رنا', 'يوسف', 'هبة', 'سامر', 'ريم', 'مازن', 'نور'];
const _lastNames = ['الحلو', 'النجار', 'سليمان', 'درويش', 'حداد', 'مراد', 'قاسم', 'منصور'];

typedef _Route = ({String from, String to, String? via, double hours, num price});

const _companies = <(String, List<_Route>)>[
  ('نجمة الطريق', [
    (from: 'دمشق', to: 'حلب', via: 'حمص', hours: 5, price: 85000),
    (from: 'حلب', to: 'دمشق', via: 'حماة', hours: 5, price: 85000),
    (from: 'دمشق', to: 'اللاذقية', via: 'طرطوس', hours: 4.5, price: 75000),
  ]),
  ('الأفق الأزرق', [
    (from: 'دمشق', to: 'حلب', via: 'حماة', hours: 5.5, price: 78000),
    (from: 'اللاذقية', to: 'دمشق', via: 'حمص', hours: 4.5, price: 72000),
  ]),
  ('جسر المدن', [
    (from: 'دمشق', to: 'دير الزور', via: 'حمص', hours: 7, price: 110000),
    (from: 'درعا', to: 'دمشق', via: null, hours: 1.5, price: 30000),
  ]),
];

/// A fictional network around [now]: past, running and upcoming trips, one
/// passenger with bookings in every state and one driver on the road. Seeded, so
/// ids survive a restart. Nothing here belongs to a real person or company.
DemoDatabase buildDemoDatabase([DateTime? now]) {
  final random = Random(20260923);
  final db = DemoDatabase({
    for (final table in const [
      'users', 'companies', 'cities', 'buses', 'bus_seats', 'drivers', 'rest_stops', 'trips', 'trip_stops', //
      'bookings', 'booking_passengers', 'booking_seats', 'seat_locks', 'tickets', 'payments', 'wallets',
      'wallet_transactions', 'qr_scan_logs', 'notifications',
    ])
      table: <Row>[],
  }, random);

  final present = (now ?? DateTime.now()).toUtc();
  const syria = Duration(hours: 3);
  final local = present.add(syria);
  final today = DateTime.utc(local.year, local.month, local.day).subtract(syria);
  String iso(DateTime time) => time.toUtc().toIso8601String();
  Duration hours(num value) => Duration(minutes: (value * 60).round());
  T pick<T>(List<T> items) => items[random.nextInt(items.length)];
  String personName() => '${pick(_firstNames)} ${pick(_lastNames)}';
  String nationalId() => '000000${random.nextInt(100000).toString().padLeft(5, '0')}';

  var phones = 0;
  Row user(String role, String email, String name) => db.insert('users', {
        'full_name': name,
        'email': email,
        'phone': '09000${(++phones).toString().padLeft(5, '0')}',
        'role': role,
        'status': 'active',
        'avatar_url': null,
      });

  final passenger = user('passenger', demoPassengerEmail, 'ليلى سليمان');
  final driverUser = user('driver', demoDriverEmail, 'سامر حداد');
  final cityIds = {
    for (final name in _cities) name: db.insert('cities', {'name': name, 'is_active': true})['id'] as String,
  };
  final wallet = db.insert('wallets', {'user_id': passenger['id'], 'balance': 0});

  void move(DateTime at, String type, String source, num amount, {String? bookingId}) {
    wallet['balance'] += type == 'credit' ? amount : -amount;
    db.insert('wallet_transactions', {
      'wallet_id': wallet['id'],
      'booking_id': bookingId,
      'transaction_type': type,
      'source_type': source,
      'amount': amount,
      'status': 'success',
      'notes': null,
      'balance_after': wallet['balance'],
      'created_at': iso(at),
    });
  }

  /// Adds a booking with its passengers, seats, tickets and payment.
  Row book(Row trip, int count, String status, {Row? booker, String mode = 'group', int? rating, DateTime? at}) {
    final stops = db.where('trip_stops', 'trip_id', trip['id']).toList();
    final paid = status != 'pending';
    final cancelled = status == 'cancelled';
    final total = ((trip['price_offer'] ?? trip['price']) as num) * count;
    final created = at ?? present.subtract(hours(6 + random.nextInt(48)));
    final booking = db.insert('bookings', {
      'trip_id': trip['id'],
      'booker_user_id': booker?['id'],
      'from_trip_stop_id': stops.first['id'],
      'to_trip_stop_id': stops.last['id'],
      'count_passengers': count,
      'payment_status': !paid ? 'pending' : cancelled ? 'refunded' : 'success',
      'booking_status': status,
      'price_total': total,
      'ticket_mode': mode,
      'rating_value': rating,
      'created_at': iso(created),
    });
    final taken = {
      for (final other in db.where('bookings', 'trip_id', trip['id']))
        for (final seat in db.where('booking_seats', 'booking_id', other['id'])) seat['bus_seat_id'],
    };
    final seats = db.where('bus_seats', 'bus_id', trip['bus_id']).where((s) => !taken.contains(s['id'])).toList()
      ..shuffle(random);
    final boarded = status == 'boarded' || status == 'completed';

    void ticket(String? passengerId) => db.insert('tickets', {
          'booking_id': booking['id'],
          'booking_passenger_id': passengerId,
          'ticket_type': mode,
          'ticket_code': 'TCK-${db.hex(12).toUpperCase()}',
          'qr_token': db.hex(64),
          'status': cancelled ? 'cancelled' : status == 'completed' ? 'completed' : boarded ? 'boarded' : 'issued',
          'boarded_at': boarded ? iso(DateTime.parse(trip['departure_datetime']).subtract(hours(.3))) : null,
        });

    for (var i = 0; i < count; i++) {
      final person = db.insert('booking_passengers', {
        'booking_id': booking['id'],
        'user_id': i == 0 ? (booker?['id']) : null,
        'full_name': i == 0 && booker != null ? booker['full_name'] : personName(),
        'phone': i == 0 && booker != null ? booker['phone'] : '0900000${random.nextInt(1000).toString().padLeft(3, '0')}',
        'national_id': nationalId(),
      });
      // An unpaid booking holds no seat until it is paid.
      if (paid) {
        db.insert('booking_seats', {
          'booking_id': booking['id'],
          'bus_seat_id': seats[i]['id'],
          'from_trip_stop_id': stops.first['id'],
          'to_trip_stop_id': stops.last['id'],
          'status': cancelled ? 'cancelled' : 'confirmed',
        });
        if (mode == 'individual') ticket(person['id']);
      }
    }
    if (paid && mode == 'group') ticket(null);
    if (paid) {
      db.insert('payments', {
        'booking_id': booking['id'],
        'amount': total,
        'payment_method': booker == null ? 'office_cash' : 'wallet',
        'status': booking['payment_status'],
        'paid_at': booking['created_at'],
      });
    }
    if (paid && booker != null) {
      move(created, 'debit', 'booking', total, bookingId: booking['id']);
      if (cancelled) move(created.add(hours(2)), 'credit', 'refund', total, bookingId: booking['id']);
    }
    return booking;
  }

  final driverTrips = <Row>[];
  var demoDriverAssigned = false;
  for (final (index, (name, routes)) in _companies.indexed) {
    final company = db.insert('companies', {'name': name, 'status': 'active'});
    final restStop = db.insert('rest_stops', {'company_id': company['id'], 'name': 'استراحة $name'});
    final fleet = [
      for (var i = 0; i < 2; i++)
        () {
          final isDemoDriver = !demoDriverAssigned;
          demoDriverAssigned = true;
          final layout = i == 0 ? '2_2' : '2_1';
          final total = i == 0 ? 40 : 30;
          final columns = i == 0 ? 'ABCD' : 'ABC';
          final bus = db.insert('buses', {
            'company_id': company['id'],
            'number_bus': '${index + 1}0${i + 1}-${1000 + random.nextInt(9000)}',
            'seat_layout_type': layout,
            'total_seats': total,
          });
          for (var seat = 0; seat < total; seat++) {
            db.insert('bus_seats', {
              'bus_id': bus['id'],
              'seat_number': seat + 1,
              'column_position': columns[seat % columns.length],
              'is_active': true,
            });
          }
          final person = isDemoDriver ? driverUser : user('driver', 'driver$index$i@demo.bolman.app', personName());
          final driver = db.insert('drivers', {'company_id': company['id'], 'user_id': person['id'], 'status': 'active'});
          return (bus: bus, driver: driver, isDemo: isDemoDriver);
        }(),
    ];

    Row addTrip(_Route route, DateTime departure, ({Row bus, Row driver, bool isDemo}) vehicle, {bool offer = false}) {
      final arrival = departure.add(hours(route.hours));
      final trip = db.insert('trips', {
        'company_id': company['id'],
        'bus_id': vehicle.bus['id'],
        'driver_id': vehicle.driver['id'],
        'origin_city_id': cityIds[route.from],
        'destination_city_id': cityIds[route.to],
        'departure_datetime': iso(departure),
        'expected_arrival_datetime': iso(arrival),
        'price': route.price,
        'status': arrival.isBefore(present) ? 'completed' : departure.isAfter(present) ? 'scheduled' : 'active',
        'offer_is': offer,
        'price_offer': offer ? route.price * .8 : null,
        'title_offer': offer ? 'خصم 20% لفترة محدودة' : null,
      });
      final middle = departure.add(hours(route.hours / 2));
      final stops = <Row>[
        {'stop_type': 'city', 'city_id': trip['origin_city_id'], 'time_departure': iso(departure), 'is_boarding_allowed': true},
        if (route.via != null)
          {
            'stop_type': 'city',
            'city_id': cityIds[route.via],
            'time_arrival': iso(middle),
            'time_departure': iso(middle.add(hours(.2))),
            'is_boarding_allowed': true,
            'is_dropoff_allowed': true,
          },
        if (route.hours >= 5)
          {
            'stop_type': 'rest_stop',
            'rest_stop_id': restStop['id'],
            'time_arrival': iso(middle.add(hours(.8))),
            'time_departure': iso(middle.add(hours(1.2))),
          },
        {'stop_type': 'city', 'city_id': trip['destination_city_id'], 'time_arrival': iso(arrival), 'is_dropoff_allowed': true},
      ];
      for (final (order, stop) in stops.indexed) {
        db.insert('trip_stops', {
          'trip_id': trip['id'],
          'order_stop': order + 1,
          'city_id': null,
          'rest_stop_id': null,
          'time_arrival': null,
          'time_departure': null,
          'is_boarding_allowed': false,
          'is_dropoff_allowed': false,
          ...stop,
        });
      }
      if (vehicle.isDemo) driverTrips.add(trip);
      return trip;
    }

    void fill(Row trip, int bookings) {
      for (var i = 0; i < bookings; i++) {
        final status = switch (trip['status']) {
          'completed' => 'completed',
          'active' => i.isEven ? 'boarded' : 'confirmed',
          _ => 'confirmed',
        };
        book(trip, 1 + random.nextInt(3), status, mode: i % 3 == 0 ? 'individual' : 'group');
      }
    }

    for (var day = -6; day <= 8; day++) {
      for (final (slot, route) in routes.indexed) {
        final departure = today.add(Duration(days: day, hours: 7 + slot * 5 + index));
        final vehicle = fleet[(day + slot) % 2];
        // Leaves room for the demo driver's running trip, added below.
        final arrival = departure.add(hours(route.hours));
        if (vehicle.isDemo && departure.isBefore(present.add(hours(5))) && arrival.isAfter(present.subtract(hours(1)))) {
          continue;
        }
        final trip = addTrip(route, departure, vehicle, offer: day > 0 && (day + slot + index) % 4 == 0);
        fill(trip, day < 0 ? 9 : max(2, 8 - day));
      }
    }
    // The demo driver is always on the road, whatever the time of day.
    if (index == 0) fill(addTrip(routes.first, present.subtract(hours(.75)), fleet.first), 11);
  }

  final trips = db.rows('trips').toList()
    ..sort((a, b) => (a['departure_datetime'] as String).compareTo(b['departure_datetime'] as String));
  final past = trips.where((t) => t['status'] == 'completed').toList().reversed.toList();
  final future = trips
      .where((t) => t['status'] == 'scheduled' && DateTime.parse(t['departure_datetime']).isAfter(present.add(hours(20))))
      .toList();

  move(present.subtract(const Duration(days: 12)), 'credit', 'syriatel_cash', 500000);
  book(past[6], 1, 'completed', booker: passenger, rating: 5, at: present.subtract(const Duration(days: 9)));
  book(past[2], 2, 'completed', booker: passenger, at: present.subtract(const Duration(days: 7)));
  move(present.subtract(const Duration(days: 4)), 'credit', 'office_topup', 400000);
  book(future[5], 1, 'cancelled', booker: passenger, at: present.subtract(const Duration(days: 3)));
  book(future[1], 2, 'confirmed', booker: passenger, mode: 'individual', at: present.subtract(const Duration(days: 1)));
  book(future[3], 1, 'pending', booker: passenger, at: present.subtract(hours(3)));

  void notify(Row to, String title, String message, String type, num hoursAgo, {bool read = false}) =>
      db.insert('notifications', {
        'user_id': to['id'],
        'title': title,
        'message': message,
        'type': type,
        'is_read': read,
        'created_at': iso(present.subtract(hours(hoursAgo))),
      });
  notify(passenger, 'حجزك مؤكد', 'صدرت تذاكرك. أظهر رمز QR للسائق عند الصعود.', 'booking', 24);
  notify(passenger, 'حجز بانتظار الدفع', 'ادفع من محفظتك لتثبيت مقعدك.', 'booking', 3);
  notify(passenger, 'قيّم رحلتك', 'كيف كانت رحلتك الأخيرة؟', 'rating', 70, read: true);
  notify(driverUser, 'رحلتك بدأت', 'امسح تذاكر الركاب قبل الانطلاق.', 'trip_notice', 1);
  return db;
}
