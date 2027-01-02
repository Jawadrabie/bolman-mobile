// flutter test integration_test --dart-define=DEMO_MODE=true -d <device>
import 'package:bolman_mobile/app/di/app_dependencies.dart';
import 'package:bolman_mobile/app/settings_cubit.dart';
import 'package:bolman_mobile/data/demo/demo_store.dart';
import 'package:bolman_mobile/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bolman_mobile/features/tickets/data/pigeon_boarding_pass_service.dart';
import 'package:bolman_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/booking_flow.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a booked ticket reaches the native boarding pass', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(OnboardingScreen.seenKey, true);
    final boardingPass = PigeonBoardingPassService(language: () => 'en');
    await boardingPass.clear();
    final deps = AppDependencies.demo(
      store: DemoStore(language: () => 'en'),
      boardingPass: boardingPass,
    );
    await tester.pumpWidget(buildBolmanApp(deps, SettingsCubit(const SettingsState(locale: 'en'))));
    await bookSeatTen(tester, deps);
    // Saved by the native side a moment after the ticket appears.
    expect(await boardingPass.savedBookings.firstWhere((ids) => ids.isNotEmpty), hasLength(1));
  });
}
