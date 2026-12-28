import 'dart:async';
import 'dart:math';

import '../../core/datetime_utils.dart';
import '../../features/booking/domain/booking.dart';
import '../../features/booking/domain/booking_rules.dart';
import '../../features/booking/domain/seat_status.dart';
import '../../features/driver/domain/driver_manifest_row.dart';
import '../../features/notifications/domain/notification_item.dart';
import '../../features/search/domain/trip.dart';
import '../../features/tickets/domain/ticket.dart';
import '../../features/wallet/domain/wallet.dart';
import 'demo_names.dart';
import 'demo_records.dart';
import 'demo_seed.dart';

/// In-memory stand-in for the Postgres functions the app calls.
///
/// Error texts match what the server raises, so demo mode goes through the same
/// error mapping as production.
class DemoStore {
  DemoStore({DateTime Function()? clock, String Function()? language})
      : now = clock ?? syriaNow,
        _language = language ?? _arabic {
    seedDemoStore(this);
  }

  static const seatCount = 40;

  /// This seat looks free, but another passenger takes it at the moment the
  /// user tries to lock it. That makes the race easy to show and to test.
  static const contestedSeat = 7;
  static const otherPassengerId = 'demo-other-passenger';

  final DateTime Function() now;
  final String Function() _language;
  static String _arabic() => 'ar';
  final Random _random = Random(20);
  final List<City> cities = [];
  final List<DemoTrip> trips = [];
  final List<DemoBooking> bookings = [];
  final Map<String, DemoUser> users = {};
  final Map<String, List<DemoSeatLock>> _locks = {};
  final _changes = StreamController<void>.broadcast();
  DemoUser? signedIn;

  Stream<void> get notificationChanges => _changes.stream;

  String newId([int length = 32]) =>
      List.generate(length, (_) => _random.nextInt(16).toRadixString(16)).join();

  String text(String arabic) => _language() == 'en' ? demoEnglish[arabic] ?? arabic : arabic;

  DemoUser requireUser() => signedIn ?? (throw Exception('Authentication required'));

  DemoTrip tripById(String id) => trips.firstWhere((t) => t.trip.id == id);

  DemoBooking ownBooking(String id) {
    final userId = requireUser().profile.id;
    return bookings.firstWhere(
      (b) => b.id == id && b.userId == userId,
      orElse: () => throw Exception('Booking not found'),
    );
  }

  // Seats

  static String seatId(String tripId, int number) => '$tripId-seat-$number';
  static int seatNumber(String seatId) => int.parse(seatId.split('-').last);

  List<SeatStatus> seatStatus(String tripId, String from, String to, {String? ignoreBookingId}) {
    final trip = tripById(tripId);
    final userId = signedIn?.profile.id;
    final fromOrder = trip.orderOf(from), toOrder = trip.orderOf(to);
    bool overlaps(String otherFrom, String otherTo) =>
        BookingRules.segmentsOverlap(fromOrder, toOrder, trip.orderOf(otherFrom), trip.orderOf(otherTo));

    final booked = {
      for (final b in bookings)
        if (b.trip == trip && b.holdsSeats && b.id != ignoreBookingId && overlaps(b.from, b.to)) ...b.seatIds,
    };
    final locks = {
      for (final l in _activeLocks(tripId))
        if (overlaps(l.from, l.to)) l.seatId: l.userId,
    };
    return [
      for (var n = 1; n <= seatCount; n++)
        SeatStatus(
          id: seatId(tripId, n),
          number: n,
          column: 'ABCD'[(n - 1) % 4],
          status: booked.contains(seatId(tripId, n))
              ? 'reserved'
              : locks.containsKey(seatId(tripId, n))
                  ? 'locked'
                  : 'available',
          isOwnLock: userId != null && locks[seatId(tripId, n)] == userId,
        ),
    ];
  }

  List<DemoSeatLock> _activeLocks(String tripId) =>
      (_locks[tripId] ??= [])..removeWhere((l) => !l.expiresAt.isAfter(now()));

  void lockSeats(String tripId, String from, String to, List<String> seatIds) {
    final userId = requireUser().profile.id;
    if (seatIds.contains(seatId(tripId, contestedSeat))) _letOtherPassengerIn(tripId, from, to);
    _requireSelectable(tripId, from, to, seatIds);
    // The selection replaces the user's earlier locks on this trip.
    final locks = _activeLocks(tripId)..removeWhere((l) => l.userId == userId);
    final expiresAt = now().add(BookingRules.seatLockTtl);
    locks.addAll([
      for (final id in seatIds)
        DemoSeatLock(seatId: id, userId: userId, from: from, to: to, expiresAt: expiresAt),
    ]);
  }

  void _letOtherPassengerIn(String tripId, String from, String to) {
    final id = seatId(tripId, contestedSeat);
    if (seatStatus(tripId, from, to).firstWhere((s) => s.id == id).status != 'available') return;
    _activeLocks(tripId).add(DemoSeatLock(
      seatId: id,
      userId: otherPassengerId,
      from: from,
      to: to,
      expiresAt: now().add(BookingRules.seatLockTtl),
    ));
  }

  void _requireSelectable(String tripId, String from, String to, List<String> seatIds,
      {String? ignoreBookingId}) {
    final seats = {
      for (final s in seatStatus(tripId, from, to, ignoreBookingId: ignoreBookingId)) s.id: s,
    };
    for (final id in seatIds) {
      final seat = seats[id];
      if (seat == null) throw Exception('One or more seats do not belong to the trip bus');
      if (!seat.selectable) {
        throw Exception('Seat ${seat.number} is not available. Current status: ${seat.status}');
      }
    }
  }

  // Bookings

  String confirmBooking({
    required String tripId,
    required String from,
    required String to,
    required List<String> seatIds,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  }) {
    final user = requireUser();
    if (seatIds.isEmpty || seatIds.length != passengers.length) {
      throw Exception('Seat count must equal passenger count');
    }
    final held = {
      for (final l in _activeLocks(tripId))
        if (l.userId == user.profile.id && l.from == from && l.to == to) l.seatId,
    };
    if (!held.containsAll(seatIds)) {
      throw Exception('Valid seat locks are required for all selected seats');
    }
    final trip = tripById(tripId);
    if (trip.status != 'scheduled') throw Exception('Trip not found or not available for booking');

    final booking = DemoBooking(
      id: newId(),
      userId: user.profile.id,
      trip: trip,
      from: from,
      to: to,
      ticketMode: ticketMode,
      passengers: toPassengers(passengers),
      seatIds: [...seatIds],
      total: BookingRules.total(pricePerSeat: trip.trip.finalPrice, seats: seatIds.length),
      createdAt: now(),
    );
    _charge(user, booking, booking.total);
    issueTickets(booking);
    bookings.add(booking);
    _activeLocks(tripId).removeWhere((l) => l.userId == user.profile.id);
    _notify(user, 'تم تأكيد الحجز', '${text(trip.trip.originName)} - ${text(trip.trip.destinationName)}',
        'booking');
    return booking.id;
  }

  void payPending(String id) {
    final user = requireUser();
    final b = ownBooking(id);
    if (b.status != 'pending') throw Exception('Booking is not pending');
    var seatIds = b.seatIds;
    if (seatIds.isEmpty) {
      final free = seatStatus(b.trip.trip.id, b.from, b.to)
          .where((s) => s.available && s.number != contestedSeat)
          .take(b.passengers.length)
          .map((s) => s.id)
          .toList();
      if (free.length < b.passengers.length) throw Exception('Seats are not available');
      seatIds = free;
    } else {
      _requireSelectable(b.trip.trip.id, b.from, b.to, b.seatIds);
    }
    _charge(user, b, b.total);
    b
      ..seatIds = seatIds
      ..status = 'confirmed'
      ..paymentStatus = 'success';
    issueTickets(b);
    _notify(user, 'تم الدفع', 'تم إصدار تذاكرك', 'booking');
  }

  void cancelBooking(String id) {
    final user = requireUser();
    final b = ownBooking(id);
    if (b.status != 'confirmed' && b.status != 'pending') {
      throw Exception('Booking cannot be cancelled');
    }
    _requireBeforeCutoff(b);
    if (b.paymentStatus == 'success') {
      _credit(user, b.total, 'refund');
      b.paymentStatus = 'refunded';
    }
    b
      ..status = 'cancelled'
      ..tickets = [for (final t in b.tickets) _withStatus(t, 'cancelled')];
    _notify(user, 'تم إلغاء الحجز', 'أعيد المبلغ إلى محفظتك', 'booking');
  }

  void modifyBooking({
    required String id,
    required String from,
    required String to,
    required List<String> seatIds,
    required List<PassengerDraft> passengers,
    required String ticketMode,
  }) {
    final user = requireUser();
    final b = ownBooking(id);
    if (b.status != 'confirmed') throw Exception('Booking cannot be modified');
    _requireBeforeCutoff(b);
    if (seatIds.isEmpty || seatIds.length != passengers.length) {
      throw Exception('Seat count must equal passenger count');
    }
    _requireSelectable(b.trip.trip.id, from, to, seatIds, ignoreBookingId: id);
    final total = BookingRules.total(pricePerSeat: b.trip.trip.finalPrice, seats: seatIds.length);
    final difference = total - b.total;
    if (difference > 0) _charge(user, b, difference);
    if (difference < 0) _credit(user, -difference, 'refund');
    b
      ..from = from
      ..to = to
      ..seatIds = [...seatIds]
      ..passengers = toPassengers(passengers)
      ..ticketMode = ticketMode
      ..total = total;
    issueTickets(b);
  }

  void _requireBeforeCutoff(DemoBooking b) {
    if (!BookingRules.canStillChange(departure: b.trip.trip.departure, now: now())) {
      throw Exception('Change cutoff passed: one hour before departure');
    }
  }

  List<BookingPassenger> toPassengers(List<PassengerDraft> drafts) => [
        for (final p in drafts)
          BookingPassenger(id: newId(), fullName: p.fullName, nationalId: p.nationalId, phone: p.phone),
      ];

  void issueTickets(DemoBooking b) {
    Ticket ticket(String type, [BookingPassenger? p]) => Ticket(
          id: newId(),
          bookingId: b.id,
          type: type,
          code: 'BLM-${newId(6).toUpperCase()}',
          qr: newId(64),
          status: 'issued',
          passengerId: p?.id,
          passengerName: p?.fullName,
        );
    b.tickets =
        b.ticketMode == 'group' ? [ticket('group')] : [for (final p in b.passengers) ticket('individual', p)];
  }

  // Wallet

  void _charge(DemoUser user, DemoBooking booking, double amount) {
    if (user.balance < amount) throw Exception('Insufficient wallet balance');
    user.balance -= amount;
    _record(user, 'debit', 'booking', amount);
    booking.payments
        .add(PaymentRecord(id: newId(), method: 'wallet', status: 'success', amount: amount, paidAt: now()));
  }

  void _credit(DemoUser user, double amount, String source) {
    user.balance += amount;
    _record(user, 'credit', source, amount);
  }

  void _record(DemoUser user, String type, String source, double amount) => user.transactions.insert(
        0,
        WalletTx(
          id: newId(),
          type: type,
          source: source,
          status: 'success',
          amount: amount,
          balanceAfter: user.balance,
          createdAt: now(),
        ),
      );

  void _notify(DemoUser user, String title, String message, String type) {
    user.notifications.insert(
      0,
      NotificationItem(
          id: newId(), title: text(title), message: text(message), type: type, read: false, createdAt: now()),
    );
    _changes.add(null);
  }

  // Boarding

  /// Same order of checks as `scan_ticket_qr` on the server.
  ScanResult scan(String token, {String? expectedTripId}) {
    final driverId = _requireDriver();
    for (final b in bookings) {
      final index = b.tickets.indexWhere((t) => t.qr == token);
      if (index < 0) continue;
      final ticket = b.tickets[index];
      final count = ticket.type == 'individual' ? 1 : b.passengers.length;
      ScanResult result(String code, String message) => ScanResult(
            scanResult: code,
            message: text(message),
            bookingId: b.id,
            ticketId: ticket.id,
            ticketType: ticket.type,
            bookingStatus: b.status,
            passengerName: ticket.passengerName == null ? null : text(ticket.passengerName!),
            passengerCount: count,
          );
      if (b.trip.driverUserId != driverId) return result('invalid', 'السائق غير مكلّف بهذه الرحلة');
      if (expectedTripId != null && b.trip.trip.id != expectedTripId) {
        return result('invalid', 'هذه التذكرة لرحلة أخرى. افتح صفحة الرحلة الصحيحة ثم امسح مجدداً');
      }
      if (ticket.status == 'cancelled') return result('cancelled', 'التذكرة ملغاة');
      if (ticket.status == 'boarded' || ticket.status == 'completed') {
        return result('already_boarded', 'تم استخدام التذكرة مسبقاً');
      }
      board(b, index);
      return result('valid', 'تم تأكيد الصعود');
    }
    return ScanResult(scanResult: 'invalid', message: text('QR غير صالح'), passengerCount: 0);
  }

  void board(DemoBooking b, int ticketIndex) {
    final ticket = b.tickets[ticketIndex];
    b.tickets[ticketIndex] = _withStatus(ticket, 'boarded');
    b.boardedAt[ticket.id] = now();
    b.status = b.tickets.every((t) => t.status == 'boarded') ? 'boarded' : 'partially_boarded';
  }

  List<DriverManifestRow> manifest(String tripId) {
    final driverId = _requireDriver();
    return [
      for (final b in bookings)
        if (b.trip.trip.id == tripId && b.trip.driverUserId == driverId && b.holdsSeats)
          for (var i = 0; i < b.passengers.length; i++) _manifestRow(b, i),
    ];
  }

  DriverManifestRow _manifestRow(DemoBooking b, int i) {
    final p = b.passengers[i];
    final ticket = b.ticketMode == 'group' ? b.tickets.first : b.tickets[i];
    return DriverManifestRow(
      bookingId: b.id,
      bookingStatus: b.status,
      ticketMode: b.ticketMode,
      passengerId: p.id,
      passengerName: text(p.fullName),
      passengerPhone: p.phone,
      nationalId: p.nationalId,
      seatNumber: seatNumber(b.seatIds[i]),
      ticketId: ticket.id,
      ticketType: ticket.type,
      ticketStatus: ticket.status,
      boardedAt: b.boardedAt[ticket.id],
    );
  }

  void completeTrip(String tripId) {
    final driverId = _requireDriver();
    final trip = tripById(tripId);
    if (trip.driverUserId != driverId) throw Exception('Trip is not assigned to this driver');
    trip.status = 'completed';
    for (final b in bookings.where((b) => b.trip == trip && b.holdsSeats)) {
      b
        ..status = 'completed'
        ..tickets = [for (final t in b.tickets) _withStatus(t, 'completed')];
    }
  }

  String _requireDriver() {
    final user = requireUser();
    if (!user.profile.isDriver) throw Exception('Current user is not an active driver');
    return user.profile.id;
  }

  Ticket _withStatus(Ticket t, String status) => Ticket(
        id: t.id,
        bookingId: t.bookingId,
        type: t.type,
        code: t.code,
        qr: t.qr,
        status: status,
        passengerId: t.passengerId,
        passengerName: t.passengerName,
      );
}
