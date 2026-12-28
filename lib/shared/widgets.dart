import 'package:flutter/material.dart';

import '../app/i18n/l10n.dart';
import '../app/theme.dart';

class Header extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const Header({super.key, required this.title, required this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          gradient: AppGradients.hero,
          boxShadow: AppShadows.subtle(AppColors.primary),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
                  const SizedBox(height: 6),
                  Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: .82))),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.directions_bus_rounded, color: Colors.white, size: 42),
          ],
        ),
      );
}

class Badge extends StatelessWidget {
  final String text;
  final Color color;

  const Badge({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
      );
}

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) => Badge(text: context.trStatus(status), color: AppColors.primary);
}

enum AppSnackType { success, error, info }

void showAppSnack(BuildContext context, String message, {AppSnackType type = AppSnackType.info}) {
  final color = switch (type) {
    AppSnackType.success => AppColors.success,
    AppSnackType.error => AppColors.danger,
    AppSnackType.info => AppColors.info,
  };
  final icon = switch (type) {
    AppSnackType.success => Icons.check_circle_rounded,
    AppSnackType.error => Icons.error_rounded,
    AppSnackType.info => Icons.info_rounded,
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: color,
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message, style: const TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
}
