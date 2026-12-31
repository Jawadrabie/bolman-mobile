import 'dart:convert';

import 'package:http/http.dart' as http;

import 'demo_database.dart';
import 'demo_mode.dart';
import 'demo_seed.dart';

/// Answers the HTTP calls `supabase_flutter` would send to a real project, so
/// every repository, cubit and screen runs the same code as in production.
/// State lives in memory: restarting the app restores the original data.
class DemoServer extends http.BaseClient {
  final DemoDatabase db;
  final Duration latency;
  final _passwords = <String, String>{};

  DemoServer({DemoDatabase? database, this.latency = const Duration(milliseconds: 180)})
      : db = database ?? buildDemoDatabase();

  static const _seatHolding = ['confirmed', 'partially_boarded', 'boarded', 'completed'];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final text = utf8.decode(await request.finalize().toBytes(), allowMalformed: true);
    await Future<void>.delayed(latency);
    int status;
    Object? body;
    try {
      (status, body) = _handle(request, text);
    } on DemoError catch (e) {
      (status, body) = (e.status, {'message': e.message, 'code': e.code, 'details': null, 'hint': null});
    }
    final bytes = status == 204 ? const <int>[] : utf8.encode(jsonEncode(body));
    return http.StreamedResponse(
      Stream.value(bytes),
      status,
      contentLength: bytes.length,
      request: request,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  (int, Object?) _handle(http.BaseRequest request, String text) {
    final [service, _, ...path] = request.url.pathSegments;
    if (service == 'storage') {
      throw const DemoError('الصور غير متاحة في النسخة التجريبية / Photos are not available in the demo');
    }
    final body = text.isEmpty ? <String, dynamic>{} : jsonDecode(text) as Row;
    if (service == 'auth') return _auth(path.join('/'), request, body);

    final user = _currentUser(request);
    if (path.first == 'rpc') return (200, rpc(path[1], body, user));

    final table = path.first;
    final params = request.url.queryParametersAll.map((key, values) => MapEntry(key, values.join('\u0000')));
    // Row Level Security: these tables only ever return the caller's own rows.
    if (const {'notifications', 'wallets'}.contains(table)) params['user_id'] = 'eq.${user['id']}';
    final rows = switch (request.method) {
      'GET' => db.select(table, params),
      'PATCH' => db.update(table, params, body),
      final method => throw DemoError('Unsupported method $method'),
    };
    if (request.method == 'PATCH' && !(request.headers['Prefer'] ?? '').contains('representation')) return (204, null);
    if ((request.headers['Accept'] ?? '').contains('vnd.pgrst.object')) {
      if (rows.length != 1) {
        throw DemoError('The result contains ${rows.length} rows', code: 'PGRST116', status: 406);
      }
      return (200, rows.single);
    }
    return (200, rows);
  }

  // ---------------------------------------------------------------- Auth

  (int, Object?) _auth(String path, http.BaseRequest request, Row body) {
    (int, Object?) invalid(String code, String message) => (400, {'code': 400, 'error_code': code, 'msg': message});
    switch (path) {
      case 'token' when request.url.queryParameters['grant_type'] == 'refresh_token':
        final user = db.find('users', body['refresh_token']);
        return user == null
            ? invalid('refresh_token_not_found', 'Invalid Refresh Token: Refresh Token Not Found')
            : (200, _session(user));
      case 'token':
        final user = db.where('users', 'email', '${body['email']}'.trim().toLowerCase()).firstOrNull;
        final expected = _passwords[user?['id']] ?? demoPassword;
        return user == null || body['password'] != expected
            ? invalid('invalid_credentials', 'Invalid login credentials')
            : (200, _session(user));
      case 'signup':
        final email = '${body['email']}'.trim().toLowerCase();
        if (db.where('users', 'email', email).isNotEmpty) return invalid('user_already_exists', 'User already registered');
        final data = body['data'] as Row;
        final user = db.insert('users', {
          'full_name': data['full_name'],
          'phone': data['phone'],
          'email': email,
          'role': 'passenger',
          'status': 'active',
          'avatar_url': null,
        });
        _passwords[user['id']] = body['password'];
        // A starting balance, so a new account can try a booking straight away.
        db.insert('wallets', {'user_id': user['id'], 'balance': 300000});
        return (200, _session(user));
      case 'user':
        final user = _currentUser(request);
        if (body['password'] != null) _passwords[user['id']] = body['password'];
        return (200, _authUser(user));
      case 'logout':
        return (204, null);
    }
    return invalid('demo_unavailable', 'غير متاح في النسخة التجريبية / Not available in the demo');
  }

  Row _authUser(Row user) => {
        'id': user['id'],
        'aud': 'authenticated',
        'role': 'authenticated',
        'email': user['email'],
        'app_metadata': {'provider': 'email'},
        'user_metadata': <String, dynamic>{},
        'created_at': user['created_at'],
      };

  /// Unsigned and only meaningful inside this process.
  Row _session(Row user) {
    const lifetime = 30 * 24 * 3600;
    final expiresAt = DateTime.now().millisecondsSinceEpoch ~/ 1000 + lifetime;
    String segment(Object value) => base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final token = '${segment({'alg': 'none', 'typ': 'JWT'})}.${segment({'sub': user['id'], 'exp': expiresAt})}.demo';
    return {
      'access_token': token,
      'refresh_token': user['id'],
      'token_type': 'bearer',
      'expires_in': lifetime,
      'expires_at': expiresAt,
      'user': _authUser(user),
    };
  }

  Row _currentUser(http.BaseRequest request) {
    final parts = (request.headers['Authorization'] ?? '').split('.');
    if (parts.length == 3) {
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Row;
      final user = db.find('users', payload['sub']);
      if (user != null) return user;
    }
    throw const DemoError('Authentication required', code: '42501', status: 401);
  }

  // ----------------------------------------------------------- Functions

  /// In-app versions of the Postgres functions, following the same rules:
  /// overlapping segments block a seat and a wallet never goes below zero.
  Object? rpc(String name, Row args, Row user) => switch (name) {
        'search_trips' => _searchTrips(args),
        'get_seats_status_v2' => _seats(args, user),
        'lock_seats' => _lockSeats(args, user),
        'confirm_wallet_booking' => _confirm(args, user),
        'pay_pending_booking' => _payPending(args, user),
        'cancel_booking_with_refund' => _cancel(args, user),
        'modify_booking_before_cutoff' => _modify(args, user),
        'rate_booking' => _rate(args, user),
        'driver_trip_manifest' => _manifest(args, user),
        'complete_trip' => _completeTrip(args, user),
        'scan_ticket_qr' => [_scan(args, user)],
        'register_fcm_token' => null,
        _ => throw DemoError('Could not find the function public.$name', code: 'PGRST202', status: 404),
      };

  Row _require(String table, Object? id, String message) => db.find(table, id) ?? (throw DemoError(message));

  int _order(Object? stopId) => _require('trip_stops', stopId, 'Invalid trip stops for this trip')['order_stop'];

  bool _overlaps(Row segment, int from, int to) =>
      _order(segment['from_trip_stop_id']) < to && from < _order(segment['to_trip_stop_id']);

  List<Row> _seats(Row args, Row user, {String? ignoreBookingId}) {
    final trip = _require('trips', args['p_trip_id'], 'Trip not found');
    final from = _order(args['p_from_trip_stop_id']), to = _order(args['p_to_trip_stop_id']);
    if (from >= to) throw const DemoError('Invalid segment: from stop must be before to stop');

    final reserved = {
      for (final booking in db.where('bookings', 'trip_id', trip['id']))
        if (booking['id'] != ignoreBookingId && _seatHolding.contains(booking['booking_status']))
          for (final seat in db.where('booking_seats', 'booking_id', booking['id']))
            if (seat['status'] == 'confirmed' && _overlaps(seat, from, to)) seat['bus_seat_id'],
    };
    final now = DateTime.now();
    final locks = db
        .where('seat_locks', 'trip_id', trip['id'])
        .where((lock) => DateTime.parse(lock['expires_at']).isAfter(now) && _overlaps(lock, from, to))
        .toList();

    return [
      for (final seat in db.where('bus_seats', 'bus_id', trip['bus_id']))
        () {
          final lock = locks.where((l) => l['bus_seat_id'] == seat['id']).firstOrNull;
          return <String, dynamic>{
            'bus_seat_id': seat['id'],
            'seat_number': seat['seat_number'],
            'column_position': seat['column_position'],
            'status': reserved.contains(seat['id']) ? 'reserved' : lock != null ? 'locked' : 'available',
            'is_own_lock': lock != null && lock['user_id'] == user['id'],
          };
        }(),
    ];
  }

  void _assertFree(Row args, Row user, {String? ignoreBookingId}) {
    final seatIds = args['p_bus_seat_ids'] as List;
    final free = {
      for (final seat in _seats(args, user, ignoreBookingId: ignoreBookingId))
        if (seat['status'] == 'available' || (seat['status'] == 'locked' && seat['is_own_lock'] == true)) seat['bus_seat_id'],
    };
    if (seatIds.isEmpty || !seatIds.every(free.contains)) {
      throw const DemoError('One or more selected seats are not available');
    }
  }

  void _unlock(Object? tripId, List seatIds) =>
      db.rows('seat_locks').removeWhere((l) => l['trip_id'] == tripId && seatIds.contains(l['bus_seat_id']));

  Object? _lockSeats(Row args, Row user) {
    _assertFree(args, user);
    final seatIds = args['p_bus_seat_ids'] as List;
    _unlock(args['p_trip_id'], seatIds);
    for (final seatId in seatIds) {
      db.insert('seat_locks', {
        'trip_id': args['p_trip_id'],
        'bus_seat_id': seatId,
        'user_id': user['id'],
        'from_trip_stop_id': args['p_from_trip_stop_id'],
        'to_trip_stop_id': args['p_to_trip_stop_id'],
        'expires_at': DateTime.now().add(Duration(minutes: args['p_ttl_minutes'] as int)).toUtc().toIso8601String(),
      });
    }
    return null;
  }

  List<Row> _searchTrips(Row args) {
    final results = <Row>[];
    for (final trip in db.where('trips', 'status', 'scheduled')) {
      final stops = db.where('trip_stops', 'trip_id', trip['id']).toList();
      final from = stops
          .where((s) => s['city_id'] == args['p_origin_city_id'] && s['is_boarding_allowed'] == true)
          .firstOrNull;
      final to = stops
          .where((s) => s['city_id'] == args['p_destination_city_id'] && s['is_dropoff_allowed'] == true)
          .firstOrNull;
      if (from == null || to == null || from['order_stop'] >= to['order_stop']) continue;
      final departure = from['time_departure'] as String;
      if (!departure.startsWith(args['p_travel_date'])) continue;
      final seats = _seats({
        'p_trip_id': trip['id'],
        'p_from_trip_stop_id': from['id'],
        'p_to_trip_stop_id': to['id'],
      }, const {});
      final driver = db.find('drivers', trip['driver_id']);
      results.add({
        'trip_id': trip['id'],
        'company_id': trip['company_id'],
        'company_name': db.find('companies', trip['company_id'])!['name'],
        'bus_id': trip['bus_id'],
        'from_trip_stop_id': from['id'],
        'to_trip_stop_id': to['id'],
        'from_city_name': db.find('cities', from['city_id'])!['name'],
        'to_city_name': db.find('cities', to['city_id'])!['name'],
        'departure_time': departure,
        'arrival_time': to['time_arrival'],
        'base_price': trip['price'],
        'final_price': trip['price_offer'] ?? trip['price'],
        'offer_is': trip['offer_is'],
        'title_offer': trip['title_offer'],
        'available_seats_count': seats.where((s) => s['status'] == 'available').length,
        'driver_name': db.find('users', driver?['user_id'])?['full_name'],
      });
    }
    return results..sort((a, b) => (a['departure_time'] as String).compareTo(b['departure_time'] as String));
  }

  void _moveWallet(Row user, String type, String source, num amount, String bookingId) {
    final wallet = db.where('wallets', 'user_id', user['id']).firstOrNull ?? (throw const DemoError('Wallet not found'));
    final balance = (wallet['balance'] as num) + (type == 'credit' ? amount : -amount);
    if (balance < 0) throw const DemoError('Insufficient wallet balance');
    wallet['balance'] = balance;
    db.insert('wallet_transactions', {
      'wallet_id': wallet['id'],
      'booking_id': bookingId,
      'transaction_type': type,
      'source_type': source,
      'amount': amount,
      'status': 'success',
      'notes': null,
      'balance_after': balance,
    });
  }

  /// Adds a confirmed booking's seats, then its tickets.
  void _issue(Row booking, List seatIds, List<Row> passengers) {
    for (final seatId in seatIds) {
      db.insert('booking_seats', {
        'booking_id': booking['id'],
        'bus_seat_id': seatId,
        'from_trip_stop_id': booking['from_trip_stop_id'],
        'to_trip_stop_id': booking['to_trip_stop_id'],
        'status': 'confirmed',
      });
    }
    final isGroup = booking['ticket_mode'] == 'group';
    for (final passengerId in isGroup ? <Object?>[null] : passengers.map((p) => p['id'])) {
      db.insert('tickets', {
        'booking_id': booking['id'],
        'booking_passenger_id': passengerId,
        'ticket_type': booking['ticket_mode'],
        'ticket_code': 'TCK-${db.hex(12).toUpperCase()}',
        'qr_token': db.hex(64),
        'status': 'issued',
        'boarded_at': null,
      });
    }
  }

  List<Row> _addPassengers(Object? bookingId, Row args) => [
        for (final passenger in args['p_passengers'] as List)
          db.insert('booking_passengers', {'booking_id': bookingId, 'user_id': null, ...passenger as Row}),
      ];

  void _recordPayment(Row booking) => db.insert('payments', {
        'booking_id': booking['id'],
        'amount': booking['price_total'],
        'payment_method': 'wallet',
        'status': 'success',
        'paid_at': DateTime.now().toUtc().toIso8601String(),
      });

  String _confirm(Row args, Row user) {
    final trip = _require('trips', args['p_trip_id'], 'Trip not found');
    if (!const ['scheduled', 'active'].contains(trip['status'])) {
      throw const DemoError('Trip not found or not available for booking');
    }
    final seatIds = args['p_bus_seat_ids'] as List;
    final count = (args['p_passengers'] as List).length;
    if (count != seatIds.length) throw const DemoError('Seat count must equal passenger count');
    _assertFree(args, user);

    final id = db.uuid();
    final total = ((trip['price_offer'] ?? trip['price']) as num) * count;
    // First, so a short balance leaves nothing behind.
    _moveWallet(user, 'debit', 'booking', total, id);
    final booking = db.insert('bookings', {
      'id': id,
      'trip_id': trip['id'],
      'booker_user_id': user['id'],
      'from_trip_stop_id': args['p_from_trip_stop_id'],
      'to_trip_stop_id': args['p_to_trip_stop_id'],
      'count_passengers': count,
      'payment_status': 'success',
      'booking_status': 'confirmed',
      'price_total': total,
      'ticket_mode': args['p_ticket_mode'],
      'rating_value': null,
    });
    _issue(booking, seatIds, _addPassengers(id, args));
    _recordPayment(booking);
    _unlock(trip['id'], seatIds);
    return id;
  }

  Row _ownBooking(Row args, Row user) {
    final booking = _require('bookings', args['p_booking_id'], 'Booking not found');
    if (booking['booker_user_id'] != user['id']) throw const DemoError('Booking not found');
    return booking;
  }

  Object? _payPending(Row args, Row user) {
    final booking = _ownBooking(args, user);
    if (booking['booking_status'] != 'pending') throw const DemoError('Only pending bookings can be paid');
    final free = _seats({
      'p_trip_id': booking['trip_id'],
      'p_from_trip_stop_id': booking['from_trip_stop_id'],
      'p_to_trip_stop_id': booking['to_trip_stop_id'],
    }, user).where((s) => s['status'] == 'available').take(booking['count_passengers']).toList();
    if (free.length < booking['count_passengers']) throw const DemoError('Not enough available seats on this trip');
    _moveWallet(user, 'debit', 'booking', booking['price_total'], booking['id']);
    booking.addAll({'booking_status': 'confirmed', 'payment_status': 'success'});
    _issue(
      booking,
      [for (final seat in free) seat['bus_seat_id']],
      db.where('booking_passengers', 'booking_id', booking['id']).toList(),
    );
    _recordPayment(booking);
    return booking['id'];
  }

  Object? _cancel(Row args, Row user) {
    final booking = _ownBooking(args, user);
    if (!const ['pending', 'confirmed'].contains(booking['booking_status'])) {
      throw const DemoError('Booking cannot be cancelled in its current status');
    }
    if (booking['payment_status'] == 'success') {
      _moveWallet(user, 'credit', 'refund', booking['price_total'], booking['id']);
      booking['payment_status'] = 'refunded';
    }
    booking['booking_status'] = 'cancelled';
    for (final table in ['booking_seats', 'tickets']) {
      for (final row in db.where(table, 'booking_id', booking['id'])) {
        row['status'] = 'cancelled';
      }
    }
    for (final payment in db.where('payments', 'booking_id', booking['id'])) {
      payment['status'] = 'refunded';
    }
    return booking['id'];
  }

  Object? _modify(Row args, Row user) {
    final booking = _ownBooking(args, user);
    if (booking['booking_status'] != 'confirmed') {
      throw const DemoError('Booking cannot be modified in its current status');
    }
    if ((args['p_passengers'] as List).length != booking['count_passengers']) {
      throw const DemoError('Passenger count cannot be changed');
    }
    _assertFree({...args, 'p_trip_id': booking['trip_id']}, user, ignoreBookingId: booking['id']);
    for (final table in ['tickets', 'booking_seats', 'booking_passengers']) {
      db.rows(table).removeWhere((r) => r['booking_id'] == booking['id']);
    }
    booking.addAll({
      'from_trip_stop_id': args['p_from_trip_stop_id'],
      'to_trip_stop_id': args['p_to_trip_stop_id'],
      'ticket_mode': args['p_ticket_mode'],
    });
    _issue(booking, args['p_bus_seat_ids'], _addPassengers(booking['id'], args));
    return booking['id'];
  }

  Object? _rate(Row args, Row user) {
    final booking = _ownBooking(args, user);
    if (booking['booking_status'] != 'completed') throw const DemoError('Booking can be rated only after completion');
    if (booking['rating_value'] != null) throw const DemoError('Booking already rated');
    booking['rating_value'] = args['p_rating_value'];
    return null;
  }

  Row _driverOf(Row user) =>
      db.where('drivers', 'user_id', user['id']).firstOrNull ??
      (throw const DemoError('Current user is not an active driver'));

  Row _assignedTrip(Row args, Row user) {
    final trip = _require('trips', args['p_trip_id'], 'Trip not found');
    if (trip['driver_id'] != _driverOf(user)['id']) throw const DemoError('Driver is not assigned to this trip');
    return trip;
  }

  List<Row> _manifest(Row args, Row user) {
    final trip = _assignedTrip(args, user);
    final rows = <Row>[];
    for (final booking in db.where('bookings', 'trip_id', trip['id'])) {
      if (!_seatHolding.contains(booking['booking_status'])) continue;
      final seats = db.where('booking_seats', 'booking_id', booking['id']).toList();
      final tickets = db.where('tickets', 'booking_id', booking['id']).toList();
      for (final (index, passenger) in db.where('booking_passengers', 'booking_id', booking['id']).indexed) {
        final ticket = tickets
            .where((t) => t['ticket_type'] == 'group' || t['booking_passenger_id'] == passenger['id'])
            .firstOrNull;
        rows.add({
          'booking_id': booking['id'],
          'booking_status': booking['booking_status'],
          'ticket_mode': booking['ticket_mode'],
          'passenger_id': passenger['id'],
          'passenger_name': passenger['full_name'],
          'passenger_phone': passenger['phone'],
          'national_id': passenger['national_id'],
          'seat_number': db.find('bus_seats', seats.elementAtOrNull(index)?['bus_seat_id'])?['seat_number'],
          'ticket_id': ticket?['id'],
          'ticket_type': ticket?['ticket_type'],
          'ticket_status': ticket?['status'] ?? 'issued',
          'boarded_at': ticket?['boarded_at'],
        });
      }
    }
    return rows..sort((a, b) => ((a['seat_number'] ?? 0) as int).compareTo((b['seat_number'] ?? 0) as int));
  }

  Object? _completeTrip(Row args, Row user) {
    final trip = _assignedTrip(args, user);
    if (!const ['active', 'scheduled'].contains(trip['status'])) {
      throw DemoError('Trip cannot be completed from status ${trip['status']}');
    }
    trip['status'] = 'completed';
    for (final booking in db.where('bookings', 'trip_id', trip['id'])) {
      if (const ['boarded', 'partially_boarded'].contains(booking['booking_status'])) booking['booking_status'] = 'completed';
      for (final ticket in db.where('tickets', 'booking_id', booking['id'])) {
        if (const ['boarded', 'issued'].contains(ticket['status'])) ticket['status'] = 'completed';
      }
    }
    return null;
  }

  Row _scan(Row args, Row user) {
    final driver = _driverOf(user);
    final token = '${args['p_qr_token']}'.replaceAll(RegExp(r'\s'), '');
    final ticket = db.where('tickets', 'qr_token', token).firstOrNull;
    if (ticket == null) return {'scan_result': 'invalid', 'passenger_count': 0, 'message': 'QR غير صالح'};
    final booking = db.find('bookings', ticket['booking_id'])!;
    final trip = db.find('trips', booking['trip_id'])!;
    final isGroup = ticket['ticket_type'] == 'group';
    final name = db.find('booking_passengers', ticket['booking_passenger_id'])?['full_name'];

    Row result(String scan, String message) {
      db.insert('qr_scan_logs', {'ticket_id': ticket['id'], 'trip_id': trip['id'], 'driver_id': driver['id'], 'scan_result': scan});
      return {
        'scan_result': scan,
        'booking_id': booking['id'],
        'ticket_id': ticket['id'],
        'ticket_type': ticket['ticket_type'],
        'booking_status': booking['booking_status'],
        'passenger_count': isGroup ? booking['count_passengers'] : 1,
        'passenger_name': name,
        'message': message,
      };
    }

    if (trip['driver_id'] != driver['id']) return result('invalid', 'السائق غير مكلّف بهذه الرحلة');
    final expected = args['p_expected_trip_id'];
    if (expected != null && expected != trip['id']) return result('invalid', 'هذه التذكرة لرحلة أخرى');
    if (ticket['status'] == 'cancelled') return result('cancelled', 'التذكرة ملغاة');
    if (ticket['status'] != 'issued') return result('already_boarded', 'تم استخدام التذكرة مسبقًا');

    ticket.addAll({'status': 'boarded', 'boarded_at': DateTime.now().toUtc().toIso8601String()});
    final waiting = db.where('tickets', 'booking_id', booking['id']).any((t) => t['status'] == 'issued');
    booking['booking_status'] = waiting ? 'partially_boarded' : 'boarded';
    return result('valid', isGroup ? 'تم تأكيد صعود جميع ركاب الحجز' : 'تم تأكيد صعود الراكب: $name');
  }

  /// A ticket still waiting to board on the driver's running trip, for trying
  /// the scanner without a camera or a printed code.
  String? sampleTicket(String email) {
    final user = db.where('users', 'email', email).firstOrNull;
    final driver = user == null ? null : db.where('drivers', 'user_id', user['id']).firstOrNull;
    for (final trip in db.where('trips', 'status', 'active').where((t) => t['driver_id'] == driver?['id'])) {
      for (final booking in db.where('bookings', 'trip_id', trip['id'])) {
        for (final ticket in db.where('tickets', 'booking_id', booking['id'])) {
          if (ticket['status'] == 'issued') return ticket['qr_token'];
        }
      }
    }
    return null;
  }
}

/// The running demo backend; only created when [isDemoMode] is true.
final demoServer = DemoServer();
