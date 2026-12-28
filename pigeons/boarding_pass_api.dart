// Regenerate with: dart run pigeon --input pigeons/boarding_pass_api.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/tickets/data/boarding_pass_api.g.dart',
    dartPackageName: 'bolman_mobile',
    kotlinOut: 'android/app/src/main/kotlin/com/example/bolman_mobile/BoardingPassApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.example.bolman_mobile'),
  ),
)
class TicketMessage {
  TicketMessage({
    required this.ticketId,
    required this.bookingId,
    required this.qrToken,
    required this.code,
    required this.passengerName,
    required this.seats,
    required this.busNumber,
    required this.companyName,
    required this.origin,
    required this.destination,
    required this.departureMillis,
    required this.languageTag,
  });

  String ticketId;
  String bookingId;
  String qrToken;
  String code;
  String? passengerName;
  List<int> seats;
  String? busNumber;
  String companyName;
  String origin;
  String destination;
  int departureMillis;
  String languageTag;
}

@HostApi()
abstract class BoardingPassHostApi {
  /// Replaces every stored ticket of the booking.
  @async
  void saveTickets(String bookingId, List<TicketMessage> tickets);

  @async
  void removeTickets(String bookingId);

  @async
  void clearTickets();

  void openBoardingPass(String bookingId, String languageTag);
}

@EventChannelApi()
abstract class BoardingPassEvents {
  /// Booking ids with stored tickets, sent again after every change.
  List<String> savedBookingIds();
}
