import '../../features/auth/domain/profile.dart';
import '../../features/booking/domain/booking.dart';
import '../../features/notifications/domain/notification_item.dart';
import '../../features/search/domain/trip.dart';
import '../../features/tickets/domain/ticket.dart';
import '../../features/wallet/domain/wallet.dart';

/// Mutable rows of the in-memory backend. Only `lib/data/demo` uses them.
class DemoUser {
  DemoUser({required this.profile, required this.password, this.walletId, this.balance = 0});

  Profile profile;
  String password;
  final String? walletId;
  double balance;
  final List<WalletTx> transactions = [];
  final List<NotificationItem> notifications = [];
}

class DemoTrip {
  DemoTrip({
    required this.trip,
    required this.stops,
    required this.driverUserId,
    required this.status,
    required this.text,
  });

  /// Gives a name in the language of the app.
  final String Function(String) text;

  final Trip trip;
  final List<TripStop> stops;
  final String driverUserId;
  String status;

  List<TripStop> viewStops() => [
        for (final s in stops)
          TripStop(
            id: s.id,
            tripId: s.tripId,
            stopType: s.stopType,
            name: text(s.name),
            cityId: s.cityId,
            order: s.order,
            arrival: s.arrival,
            departure: s.departure,
            boarding: s.boarding,
            dropoff: s.dropoff,
          ),
      ];

  int orderOf(String stopId) => stops.firstWhere((s) => s.id == stopId).order;

  /// [Trip] is immutable, so the current status is applied on the way out.
  Trip view({TripStop? from, TripStop? to}) => Trip(
        id: trip.id,
        companyId: trip.companyId,
        busId: trip.busId,
        status: status,
        companyName: text(trip.companyName),
        originName: text(from?.name ?? trip.originName),
        destinationName: text(to?.name ?? trip.destinationName),
        driverId: trip.driverId,
        busNumber: trip.busNumber,
        fromStopId: from?.id,
        toStopId: to?.id,
        originCityId: trip.originCityId,
        destinationCityId: trip.destinationCityId,
        offerTitle: trip.offerTitle == null ? null : text(trip.offerTitle!),
        driverName: trip.driverName,
        departure: from?.departure ?? trip.departure,
        arrival: to?.arrival ?? trip.arrival,
        price: trip.price,
        offerPrice: trip.offerPrice,
        isOffer: trip.isOffer,
      );
}

class DemoSeatLock {
  DemoSeatLock({
    required this.seatId,
    required this.userId,
    required this.from,
    required this.to,
    required this.expiresAt,
  });

  final String seatId, userId, from, to;
  final DateTime expiresAt;
}

class DemoBooking {
  DemoBooking({
    required this.id,
    required this.userId,
    required this.trip,
    required this.from,
    required this.to,
    required this.ticketMode,
    required this.passengers,
    required this.seatIds,
    required this.total,
    required this.createdAt,
    this.status = 'confirmed',
    this.paymentStatus = 'success',
  });

  final String id, userId;
  final DemoTrip trip;
  final DateTime createdAt;
  String from, to, ticketMode, status, paymentStatus;
  List<BookingPassenger> passengers;
  List<String> seatIds;
  double total;
  int? rating;
  List<Ticket> tickets = [];
  final List<PaymentRecord> payments = [];
  final Map<String, DateTime> boardedAt = {};

  bool get holdsSeats => status != 'cancelled' && paymentStatus == 'success';
}
