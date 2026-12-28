import 'package:bolman_mobile/core/datetime_utils.dart';
import 'package:bolman_mobile/features/booking/domain/booking.dart';
import 'package:bolman_mobile/features/tickets/data/boarding_pass_api.g.dart';
import 'package:bolman_mobile/features/tickets/data/pigeon_boarding_pass_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

class _FakeApi extends BoardingPassHostApi {
  final saved = <String, List<TicketMessage>>{};
  bool broken = false;

  @override
  Future<void> saveTickets(String bookingId, List<TicketMessage> tickets) async {
    if (broken) throw PlatformException(code: 'disk-full');
    saved[bookingId] = tickets;
  }

  @override
  Future<void> removeTickets(String bookingId) async => saved.remove(bookingId);

  @override
  Future<void> clearTickets() async => saved.clear();
}

void main() {
  late TestBackend backend;
  late _FakeApi api;
  late PigeonBoardingPassService service;

  setUp(() {
    backend = TestBackend();
    api = _FakeApi();
    service = PigeonBoardingPassService(language: () => 'ar', api: api, clock: () => backend.now);
  });

  Future<BookingDetails> booking(String trip) => backend.deps.bookings.details(
        backend.store.bookings
            .firstWhere((b) => b.trip.trip.id == trip && b.userId == backend.store.signedIn!.profile.id)
            .id,
      );

  test('individual tickets are sent with their own seat and a real point in time', () async {
    final b = await booking('trip-2-0');
    await service.sync(b);
    final sent = api.saved[b.id]!;
    expect(sent.map((t) => t.seats), [
      [11],
      [12],
    ]);
    expect(sent.first.passengerName, 'سامر');
    expect(sent.first.languageTag, 'ar');
    // The trip leaves at 07:00 in Syria, which is 04:00 UTC.
    expect(DateTime.fromMillisecondsSinceEpoch(sent.first.departureMillis, isUtc: true),
        DateTime.utc(2026, 5, 12, 4));
  });

  test('cancelled, unpaid and departed bookings are removed from the phone', () async {
    final b = await booking('trip-2-0');
    await service.sync(b);
    backend.store.cancelBooking(b.id);
    await service.sync(await booking('trip-2-0'));
    expect(api.saved, isEmpty);

    await service.sync(await booking('trip-3-1'));
    expect(api.saved, isEmpty, reason: 'not paid yet');

    final soon = await booking('trip-0-0');
    await service.sync(soon);
    expect(api.saved.keys, [soon.id]);
    backend.now = backend.now.add(const Duration(hours: 1));
    await service.sync(soon);
    expect(api.saved, isEmpty, reason: 'the bus has left');
  });

  test('a failure on the native side does not reach the booking screens', () async {
    api.broken = true;
    await expectLater(service.sync(await booking('trip-2-0')), completes);
  });

  test('Syria time converts to UTC and back', () {
    final wall = DateTime(2026, 1, 1, 1, 30);
    expect(syriaWallClockToUtc(wall), DateTime.utc(2025, 12, 31, 22, 30));
    expect(utcToSyriaWallClock(syriaWallClockToUtc(wall)), wall);
  });
}
