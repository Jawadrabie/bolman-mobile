import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/datetime_utils.dart';
import '../../booking/domain/booking.dart';
import '../domain/boarding_pass_service.dart';
import '../domain/boarding_tickets.dart';
import 'boarding_pass_api.g.dart';

class PigeonBoardingPassService implements BoardingPassService {
  PigeonBoardingPassService({
    required this.language,
    BoardingPassHostApi? api,
    DateTime Function()? clock,
  })  : _api = api ?? BoardingPassHostApi(),
        _now = clock ?? syriaNow;

  /// The app language, which can differ from the phone's.
  final String Function() language;
  final BoardingPassHostApi _api;
  final DateTime Function() _now;

  @override
  bool get isSupported => true;

  @override
  Stream<Set<String>> get savedBookings => savedBookingIds().map((ids) => ids.cast<String>().toSet());

  @override
  Future<void> sync(BookingDetails booking) => _quietly(() {
        final trip = booking.trip;
        if (trip == null || !isBoardable(booking, _now())) return _api.removeTickets(booking.id);
        final departure = syriaWallClockToUtc(trip.departure).millisecondsSinceEpoch;
        return _api.saveTickets(booking.id, [
          for (final t in booking.tickets)
            if (t.status == 'issued')
              TicketMessage(
                ticketId: t.id,
                bookingId: booking.id,
                qrToken: t.qr,
                code: t.code,
                passengerName: t.type == 'individual' ? t.passengerName : null,
                seats: seatsOfTicket(booking, t),
                busNumber: trip.busNumber,
                companyName: trip.companyName,
                origin: trip.originName,
                destination: trip.destinationName,
                departureMillis: departure,
                languageTag: language(),
              ),
        ]);
      });

  @override
  Future<void> remove(String bookingId) => _quietly(() => _api.removeTickets(bookingId));

  @override
  Future<void> clear() => _quietly(_api.clearTickets);

  @override
  Future<void> open(String bookingId) => _quietly(() => _api.openBoardingPass(bookingId, language()));

  /// The offline copy is an extra: its failure must not fail the booking itself.
  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException catch (e) {
      debugPrint('Boarding pass: $e');
    }
  }
}
