import '../core/datetime_utils.dart';

class Profile {
  final String id, fullName, role, status;
  final String? email, phone, avatarUrl;

  Profile(
      {required this.id,
      required this.fullName,
      required this.role,
      required this.status,
      this.email,
      this.phone,
      this.avatarUrl});

  bool get isDriver => role == 'driver';
  bool get isPassenger => role == 'passenger';
  bool get hasAvatar => avatarUrl != null && avatarUrl!.trim().isNotEmpty;

  /// First letter of the name — avatar fallback when no image is set.
  /// Takes a whole code point so surrogate pairs are not split.
  String get initial {
    final n = fullName.trim();
    return n.isEmpty ? '?' : String.fromCharCode(n.runes.first);
  }

  /// `avatarUrl` is nullable-by-design, so removal uses [clearAvatar] instead of passing null.
  Profile copyWith(
          {String? fullName, String? email, String? phone, String? avatarUrl, bool clearAvatar = false}) =>
      Profile(
        id: id,
        fullName: fullName ?? this.fullName,
        role: role,
        status: status,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      );

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'],
        fullName: m['full_name'] ?? '',
        role: m['role'] ?? 'passenger',
        status: m['status'] ?? 'active',
        email: m['email'],
        phone: m['phone'],
        avatarUrl: m['avatar_url'],
      );

  @override
  bool operator ==(Object other) =>
      other is Profile &&
      other.id == id &&
      other.fullName == fullName &&
      other.role == role &&
      other.status == status &&
      other.email == email &&
      other.phone == phone &&
      other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(id, fullName, role, status, email, phone, avatarUrl);
}

class City {
  final String id, name;
  City({required this.id, required this.name});
  factory City.fromMap(Map<String, dynamic> m) => City(id: m['id'], name: m['name']);
}

class Trip {
  final String id, companyId, busId, status, companyName, originName, destinationName;
  final String? driverId,
      busNumber,
      fromStopId,
      toStopId,
      originCityId,
      destinationCityId,
      offerTitle,
      driverName;
  final DateTime departure, arrival;
  final double price;
  final double? offerPrice;
  final bool isOffer;
  final int? availableSeats;
  Trip(
      {required this.id,
      required this.companyId,
      required this.busId,
      required this.status,
      required this.companyName,
      required this.originName,
      required this.destinationName,
      this.driverId,
      this.busNumber,
      this.fromStopId,
      this.toStopId,
      this.originCityId,
      this.destinationCityId,
      this.offerTitle,
      this.driverName,
      required this.departure,
      required this.arrival,
      required this.price,
      this.offerPrice,
      required this.isOffer,
      this.availableSeats});
  double get finalPrice => offerPrice ?? price;
  bool get hasSegment => fromStopId != null && toStopId != null;
  Trip withSegment({String? fromStopId, String? toStopId}) => Trip(
      id: id,
      companyId: companyId,
      busId: busId,
      status: status,
      companyName: companyName,
      originName: originName,
      destinationName: destinationName,
      driverId: driverId,
      busNumber: busNumber,
      fromStopId: fromStopId ?? this.fromStopId,
      toStopId: toStopId ?? this.toStopId,
      originCityId: originCityId,
      destinationCityId: destinationCityId,
      offerTitle: offerTitle,
      driverName: driverName,
      departure: departure,
      arrival: arrival,
      price: price,
      offerPrice: offerPrice,
      isOffer: isOffer,
      availableSeats: availableSeats);
  factory Trip.fromSearch(Map<String, dynamic> m) => Trip(
      id: m['trip_id'],
      companyId: m['company_id'],
      busId: m['bus_id'],
      status: 'scheduled',
      companyName: m['company_name'] ?? '',
      originName: m['from_city_name'] ?? '',
      destinationName: m['to_city_name'] ?? '',
      fromStopId: m['from_trip_stop_id'],
      toStopId: m['to_trip_stop_id'],
      departure: parseApiDateTime(m['departure_time']),
      arrival: parseApiDateTime(m['arrival_time']),
      price: (m['base_price'] as num).toDouble(),
      offerPrice: m['final_price'] == null ? null : (m['final_price'] as num).toDouble(),
      offerTitle: m['title_offer'],
      isOffer: m['offer_is'] ?? false,
      availableSeats: (m['available_seats_count'] as num?)?.toInt(),
      driverName: m['driver_name']);
  factory Trip.fromTable(Map<String, dynamic> m) {
    final c = m['companies'];
    final b = m['buses'];
    final o = m['origin_city'] ?? m['origin'];
    final d = m['destination_city'] ?? m['destination'];
    final dr = m['driver'];
    String? driverName;
    if (dr is Map) {
      final user = dr['user'];
      driverName = user is Map ? user['full_name'] as String? : null;
    }
    return Trip(
        id: m['id'],
        companyId: m['company_id'],
        busId: m['bus_id'],
        driverId: m['driver_id'],
        status: m['status'] ?? 'scheduled',
        companyName: c is Map ? c['name'] ?? '' : m['company_name'] ?? '',
        busNumber: b is Map ? b['number_bus'] : m['bus_number'],
        originName: o is Map ? o['name'] ?? '' : m['origin_name'] ?? '',
        destinationName: d is Map ? d['name'] ?? '' : m['destination_name'] ?? '',
        originCityId: m['origin_city_id'],
        destinationCityId: m['destination_city_id'],
        departure: parseApiDateTime(m['departure_datetime']),
        arrival: parseApiDateTime(m['expected_arrival_datetime']),
        price: (m['price'] as num).toDouble(),
        offerPrice: m['price_offer'] == null ? null : (m['price_offer'] as num).toDouble(),
        offerTitle: m['title_offer'],
        isOffer: m['offer_is'] ?? false,
        driverName: driverName);
  }
}

class TripStop {
  final String id, tripId, stopType, name;
  final String? cityId;
  final int order;
  final DateTime? arrival, departure;
  final bool boarding, dropoff;
  TripStop(
      {required this.id,
      required this.tripId,
      required this.stopType,
      required this.name,
      this.cityId,
      required this.order,
      this.arrival,
      this.departure,
      required this.boarding,
      required this.dropoff});
  factory TripStop.fromMap(Map<String, dynamic> m) {
    final c = m['cities'];
    final r = m['rest_stops'];
    return TripStop(
        id: m['id'],
        tripId: m['trip_id'],
        stopType: m['stop_type'],
        cityId: m['city_id'],
        name: c is Map
            ? c['name'] ?? ''
            : r is Map
                ? r['name'] ?? ''
                : '',
        order: (m['order_stop'] as num).toInt(),
        arrival: m['time_arrival'] == null ? null : parseApiDateTime(m['time_arrival']),
        departure: m['time_departure'] == null ? null : parseApiDateTime(m['time_departure']),
        boarding: m['is_boarding_allowed'] ?? false,
        dropoff: m['is_dropoff_allowed'] ?? false);
  }
}

class SeatStatus {
  final String id, status, column;
  final int number;
  final bool isOwnLock;
  SeatStatus(
      {required this.id,
      required this.status,
      required this.column,
      required this.number,
      this.isOwnLock = false});
  bool get available => status == 'available';
  bool get selectable => available || isOwnLock;
  factory SeatStatus.fromMap(Map<String, dynamic> m) => SeatStatus(
      id: m['bus_seat_id'],
      number: (m['seat_number'] as num).toInt(),
      column: m['column_position'] ?? '',
      status: m['status'],
      isOwnLock: m['is_own_lock'] == true);
}

class PassengerDraft {
  final String fullName, nationalId;
  final String? phone;
  PassengerDraft({required this.fullName, this.phone, required this.nationalId});
  Map<String, dynamic> toJson() => {'full_name': fullName, 'phone': phone, 'national_id': nationalId};
}

class BookingSummary {
  final String id, status, paymentStatus, ticketMode;
  final int count;
  final double total;
  final int? rating;
  final Trip? trip;
  final DateTime createdAt;
  final String? fromStopId, toStopId;
  BookingSummary(
      {required this.id,
      required this.status,
      required this.paymentStatus,
      required this.ticketMode,
      required this.count,
      required this.total,
      this.rating,
      this.trip,
      required this.createdAt,
      this.fromStopId,
      this.toStopId});
  factory BookingSummary.fromMap(Map<String, dynamic> m) => BookingSummary(
      id: m['id'],
      status: m['booking_status'],
      paymentStatus: m['payment_status'],
      ticketMode: m['ticket_mode'],
      count: (m['count_passengers'] as num).toInt(),
      total: (m['price_total'] as num).toDouble(),
      rating: (m['rating_value'] as num?)?.toInt(),
      trip: m['trips'] is Map<String, dynamic>
          ? Trip.fromTable(m['trips'])
          : m['trip'] is Map<String, dynamic>
              ? Trip.fromTable(m['trip'])
              : null,
      createdAt: parseApiDateTime(m['created_at']),
      fromStopId: m['from_trip_stop_id'],
      toStopId: m['to_trip_stop_id']);
}

class BookingPassenger {
  final String id, fullName, nationalId;
  final String? phone;
  BookingPassenger({required this.id, required this.fullName, required this.nationalId, this.phone});
  factory BookingPassenger.fromMap(Map<String, dynamic> m) => BookingPassenger(
      id: m['id'], fullName: m['full_name'] ?? '', nationalId: m['national_id'] ?? '', phone: m['phone']);
}

class BookingSeat {
  final String id;
  final String busSeatId;
  final int? seatNumber;
  BookingSeat({required this.id, required this.busSeatId, this.seatNumber});
  factory BookingSeat.fromMap(Map<String, dynamic> m) {
    final seat = m['seat'] ?? m['bus_seats'];
    return BookingSeat(
        id: m['id'],
        busSeatId: m['bus_seat_id'] ?? '',
        seatNumber: seat is Map ? (seat['seat_number'] as num?)?.toInt() : null);
  }
}

class PaymentRecord {
  final String id, method, status;
  final double amount;
  final DateTime? paidAt;
  PaymentRecord(
      {required this.id, required this.method, required this.status, required this.amount, this.paidAt});
  factory PaymentRecord.fromMap(Map<String, dynamic> m) => PaymentRecord(
      id: m['id'],
      method: m['payment_method'] ?? '',
      status: m['status'] ?? '',
      amount: (m['amount'] as num).toDouble(),
      paidAt: m['paid_at'] == null ? null : parseApiDateTime(m['paid_at']));
}

class BookingDetails {
  final String id, status, paymentStatus, ticketMode;
  final int count;
  final int? rating;
  final double total;
  final String? fromStopId, toStopId;
  final DateTime createdAt;
  final Trip? trip;
  final String? driverName;
  final List<BookingPassenger> passengers;
  final List<BookingSeat> seats;
  final List<Ticket> tickets;
  final List<PaymentRecord> payments;
  BookingDetails(
      {required this.id,
      required this.status,
      required this.paymentStatus,
      required this.ticketMode,
      required this.count,
      required this.total,
      this.rating,
      required this.createdAt,
      this.trip,
      this.fromStopId,
      this.toStopId,
      this.driverName,
      this.passengers = const [],
      this.seats = const [],
      this.tickets = const [],
      this.payments = const []});
  List<int> get seatNumbers => seats.map((e) => e.seatNumber).whereType<int>().toList();
  factory BookingDetails.fromMap(Map<String, dynamic> m) {
    final tripRaw = m['trip'] ?? m['trips'];
    Trip? trip;
    String? driverName;
    if (tripRaw is Map<String, dynamic>) {
      trip = Trip.fromTable(tripRaw);
      final driver = tripRaw['driver'];
      if (driver is Map) {
        final user = driver['user'];
        driverName = user is Map ? user['full_name'] as String? : null;
      }
    }
    final passengers = (m['booking_passengers'] as List? ?? [])
        .map((e) => BookingPassenger.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    final seats = (m['booking_seats'] as List? ?? [])
        .map((e) => BookingSeat.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    final tickets =
        (m['tickets'] as List? ?? []).map((e) => Ticket.fromMap(Map<String, dynamic>.from(e))).toList();
    final payments = (m['payments'] as List? ?? [])
        .map((e) => PaymentRecord.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    return BookingDetails(
        id: m['id'],
        status: m['booking_status'] ?? '',
        paymentStatus: m['payment_status'] ?? '',
        ticketMode: m['ticket_mode'] ?? '',
        count: (m['count_passengers'] as num?)?.toInt() ?? 0,
        total: (m['price_total'] as num).toDouble(),
        rating: (m['rating_value'] as num?)?.toInt(),
        createdAt: parseApiDateTime(m['created_at']),
        trip: trip,
        fromStopId: m['from_trip_stop_id'],
        toStopId: m['to_trip_stop_id'],
        driverName: driverName,
        passengers: passengers,
        seats: seats,
        tickets: tickets,
        payments: payments);
  }
}

class Ticket {
  final String id, bookingId, type, code, qr, status;
  final String? passengerName, passengerId;
  Ticket(
      {required this.id,
      required this.bookingId,
      required this.type,
      required this.code,
      required this.qr,
      required this.status,
      this.passengerName,
      this.passengerId});
  factory Ticket.fromMap(Map<String, dynamic> m) {
    final passenger = m['passenger'] ?? m['booking_passengers'];
    String? passengerName;
    if (passenger is Map<String, dynamic>) passengerName = passenger['full_name'] as String?;
    return Ticket(
        id: m['id'],
        bookingId: m['booking_id'],
        type: m['ticket_type'],
        code: m['ticket_code'],
        qr: m['qr_token'],
        status: m['status'],
        passengerName: passengerName,
        passengerId: m['booking_passenger_id'] as String?);
  }
}

class DriverManifestRow {
  final String bookingId, bookingStatus, ticketMode, passengerId, passengerName, ticketStatus;
  final String? passengerPhone, nationalId, ticketId, ticketType;
  final int? seatNumber;
  final DateTime? boardedAt;
  DriverManifestRow(
      {required this.bookingId,
      required this.bookingStatus,
      required this.ticketMode,
      required this.passengerId,
      required this.passengerName,
      this.passengerPhone,
      this.nationalId,
      this.seatNumber,
      this.ticketId,
      this.ticketType,
      required this.ticketStatus,
      this.boardedAt});
  static String? _pickStr(dynamic v) {
    if (v == null) return null;
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }

  factory DriverManifestRow.fromMap(Map<String, dynamic> m) => DriverManifestRow(
      bookingId: m['booking_id'],
      bookingStatus: m['booking_status'],
      ticketMode: m['ticket_mode'],
      passengerId: m['passenger_id'],
      passengerName: m['passenger_name'] ?? '',
      passengerPhone: _pickStr(m['passenger_phone'] ?? m['phone']),
      nationalId: _pickStr(m['national_id']),
      seatNumber: (m['seat_number'] as num?)?.toInt(),
      ticketId: m['ticket_id'],
      ticketType: m['ticket_type'],
      ticketStatus: m['ticket_status'] ?? '',
      boardedAt: m['boarded_at'] == null ? null : parseApiDateTime(m['boarded_at']));
}

class Wallet {
  final String id;
  final double balance;
  Wallet({required this.id, required this.balance});
  factory Wallet.fromMap(Map<String, dynamic> m) =>
      Wallet(id: m['id'], balance: (m['balance'] as num).toDouble());
}

class WalletTx {
  final String id, type, source, status;
  final double amount;
  final String? notes;
  final double? balanceAfter;
  final DateTime createdAt;
  WalletTx(
      {required this.id,
      required this.type,
      required this.source,
      required this.status,
      required this.amount,
      this.notes,
      this.balanceAfter,
      required this.createdAt});
  factory WalletTx.fromMap(Map<String, dynamic> m) => WalletTx(
      id: m['id'],
      type: m['transaction_type'],
      source: m['source_type'],
      status: m['status'],
      amount: (m['amount'] as num).toDouble(),
      notes: m['notes'],
      balanceAfter: m['balance_after'] == null ? null : (m['balance_after'] as num).toDouble(),
      createdAt: parseApiDateTime(m['created_at']));
}

class NotificationItem {
  final String id, title, message, type;
  final bool read;
  final DateTime createdAt;
  NotificationItem(
      {required this.id,
      required this.title,
      required this.message,
      required this.type,
      required this.read,
      required this.createdAt});
  factory NotificationItem.fromMap(Map<String, dynamic> m) => NotificationItem(
      id: m['id'],
      title: m['title'],
      message: m['message'],
      type: m['type'],
      read: m['is_read'] ?? false,
      createdAt: parseApiDateTime(m['created_at']));
  NotificationItem copyWith({bool? read}) => NotificationItem(
      id: id, title: title, message: message, type: type, read: read ?? this.read, createdAt: createdAt);
}

class ScanResult {
  final String scanResult, message;
  final String? bookingId, ticketId, ticketType, bookingStatus, passengerName;
  final int passengerCount;
  ScanResult(
      {required this.scanResult,
      required this.message,
      this.bookingId,
      this.ticketId,
      this.ticketType,
      this.bookingStatus,
      this.passengerName,
      required this.passengerCount});
  bool get valid => scanResult == 'valid';
  factory ScanResult.fromMap(Map<String, dynamic> m) => ScanResult(
      scanResult: m['scan_result'],
      bookingId: m['booking_id'],
      ticketId: m['ticket_id'],
      ticketType: m['ticket_type'],
      bookingStatus: m['booking_status'],
      passengerCount: (m['passenger_count'] as num?)?.toInt() ?? 0,
      passengerName: m['passenger_name'] as String?,
      message: m['message'] ?? '');
}
