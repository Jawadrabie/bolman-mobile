import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/di/app_dependencies.dart';
import 'app/missing_config_app.dart';
import 'app/settings_cubit.dart';
import 'core/config.dart';
import 'data/demo/demo_store.dart';
import 'features/tickets/data/pigeon_boarding_pass_service.dart';
import 'features/tickets/domain/boarding_pass_service.dart';
import 'features/auth/presentation/auth_cubit.dart';
import 'features/notifications/presentation/notifications_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppConfig.demoMode && !AppConfig.isConfigured) {
    runApp(const MissingConfigApp());
    return;
  }
  if (!AppConfig.demoMode) {
    await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
  }
  final settings = await SettingsCubit.load();
  final boardingPass = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? PigeonBoardingPassService(language: () => settings.state.locale)
      : const NoBoardingPassService();
  final dependencies = AppConfig.demoMode
      ? AppDependencies.demo(
          store: DemoStore(language: () => settings.state.locale),
          boardingPass: boardingPass,
        )
      : AppDependencies.supabase(boardingPass: boardingPass);
  runApp(buildBolmanApp(dependencies, settings));
  unawaited(dependencies.push.ensureInitialized());
}

Widget buildBolmanApp(AppDependencies dependencies, SettingsCubit settings) => dependencies.provideTo(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settings),
          BlocProvider(
              create: (c) => AuthCubit(
                    c.read(),
                    c.read(),
                    localData: [dependencies.bookingCache, dependencies.boardingPass],
                  )..bootstrap()),
          // Root-level: the appbar badge and the standalone /notifications page
          // must share one instance, and the page lives outside both shells.
          BlocProvider(create: (c) => NotificationsCubit(c.read(), c.read())..load()),
        ],
        child: const BolmanApp(),
      ),
    );
