import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../app/i18n/l10n.dart';
import '../app/settings_cubit.dart';
import '../app/theme.dart';

class AuthScaffold extends StatelessWidget {
  final Widget child;

  const AuthScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 1.2,
            colors: [
              dark ? AppColors.primary.withValues(alpha: .25) : AppColors.accent.withValues(alpha: .25),
              Colors.transparent,
            ],
            stops: const [0.0, 0.28],
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors:
                  dark ? [AppColors.darkBg, AppColors.darkCard] : [AppColors.lightBg, AppColors.lightTint],
            ),
          ),
          child: SafeArea(child: child),
        ),
      ),
    );
  }
}

class AuthPreferencesBar extends StatelessWidget {
  const AuthPreferencesBar({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: .55);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton.icon(
            onPressed: () => context.read<SettingsCubit>().toggleLocale(),
            icon: Icon(Icons.translate_rounded, size: 18, color: muted),
            label: Text(
              context.l10n.languageCode == 'ar' ? 'English' : 'العربية',
              style: TextStyle(color: muted, fontWeight: FontWeight.w600),
            ),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          ),
          Container(
            width: 1,
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            color: muted.withValues(alpha: .35),
          ),
          TextButton.icon(
            onPressed: () => context.read<SettingsCubit>().toggleTheme(),
            icon: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 18,
              color: muted,
            ),
            label: Text(
              context.tr('passenger.theme'),
              style: TextStyle(color: muted, fontWeight: FontWeight.w600),
            ),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          ),
        ],
      ),
    );
  }
}
