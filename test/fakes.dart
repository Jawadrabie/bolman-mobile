import 'package:bolman_mobile/app/di/app_dependencies.dart';
import 'package:bolman_mobile/data/demo/demo_network.dart';
import 'package:bolman_mobile/data/demo/demo_seed.dart';
import 'package:bolman_mobile/data/demo/demo_store.dart';
import 'package:bolman_mobile/features/booking/domain/booking.dart';
import 'package:bolman_mobile/features/tickets/domain/boarding_pass_service.dart';

/// The demo backend with a clock the test controls and no waiting.
class TestBackend {
  TestBackend({this.boardingPass = const NoBoardingPassService()}) {
    signIn(DemoAccounts.passengerEmail);
  }

  DateTime now = DateTime(2026, 5, 10, 9);
  final BoardingPassService boardingPass;
  late final store = DemoStore(clock: () => now);
  late final network = DemoNetwork(normalLatency: Duration.zero, slowLatency: Duration.zero);
  late final deps = AppDependencies.demo(store: store, network: network, boardingPass: boardingPass);

  void signIn(String email) => store.signedIn = store.users[email];
  void goOffline() => network.mode.value = DemoNetworkMode.offline;
  void goOnline() => network.mode.value = DemoNetworkMode.normal;
}

class RecordingBoardingPass extends NoBoardingPassService {
  RecordingBoardingPass();
  final synced = <BookingDetails>[];
  final removed = <String>[];
  int cleared = 0;

  @override
  Future<void> sync(BookingDetails booking) async => synced.add(booking);
  @override
  Future<void> remove(String bookingId) async => removed.add(bookingId);
  @override
  Future<void> clear() async => cleared++;
}
