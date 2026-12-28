import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/settings_cubit.dart';
import '../../../app/theme.dart';
import '../../../shared/cards.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../demo/demo_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(context.tr('passenger.settings')),
          leading: const BackButton(),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            GlassCard(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.language),
                    title: Text(context.tr('passenger.language')),
                    onTap: () => context.read<SettingsCubit>().toggleLocale(),
                  ),
                  ListTile(
                    leading: const Icon(Icons.dark_mode),
                    title: Text(context.tr('passenger.theme')),
                    onTap: () => context.read<SettingsCubit>().toggleTheme(),
                  ),
                  const DemoNetworkTile(),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: Text(context.tr('passenger.logout')),
                    onTap: () => context.read<AuthCubit>().logout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
