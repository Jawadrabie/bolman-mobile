import 'package:bolman_mobile/app/di/app_dependencies.dart';
import 'package:bolman_mobile/app/settings_cubit.dart';
import 'package:bolman_mobile/data/demo/demo_network.dart';
import 'package:bolman_mobile/data/demo/demo_store.dart';
import 'package:bolman_mobile/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bolman_mobile/features/search/presentation/home_screen.dart';
import 'package:bolman_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'booking_flow.dart';
import 'fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final (locale, textScale) in [('ar', 1.0), ('en', 1.0), ('ar', 1.5), ('en', 1.5)]) {
    testWidgets('a passenger books a seat and sees the ticket ($locale, text x$textScale)', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({OnboardingScreen.seenKey: true});
      final store = DemoStore();
      final deps = AppDependencies.demo(store: store, network: DemoNetwork(normalLatency: Duration.zero));

      await tester.pumpWidget(buildBolmanApp(deps, SettingsCubit(SettingsState(locale: locale))));
      await bookSeatTen(tester, deps);

      // Android's back button leaves the ticket instead of closing the app.
      await tester.binding.handlePopRoute();
      await advance(tester, 20);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(store.signedIn!.balance, 190000);
      await tester.pumpWidget(const SizedBox());
      await advance(tester, 30);
    });
  }
}
