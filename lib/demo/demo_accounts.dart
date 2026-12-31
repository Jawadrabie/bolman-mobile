import 'package:flutter/material.dart';

import '../app/i18n/l10n.dart';
import '../app/theme.dart';
import '../shared/widgets.dart';
import 'demo_mode.dart';

/// One-tap sign-in shown on the login screen of demo builds.
class DemoAccounts extends StatelessWidget {
  final void Function(String email)? onSelect;

  const DemoAccounts({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget button(IconData icon, String label, String email) => Expanded(
          child: FilledButton.icon(
            onPressed: onSelect == null ? null : () => onSelect!(email),
            icon: Icon(icon, size: 20),
            label: Text(context.tr(label)),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('demo.title'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(context.tr('demo.hint'), style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            Row(children: [
              button(Icons.person_outline_rounded, 'demo.passenger', demoPassengerEmail),
              const SizedBox(width: AppSpacing.sm),
              button(Icons.directions_bus_outlined, 'demo.driver', demoDriverEmail),
            ]),
          ],
        ),
      ),
    );
  }
}

/// Keeps the phone layout when the demo is opened in a wide browser window.
class DemoFrame extends StatelessWidget {
  final Widget child;

  const DemoFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= 600) return child;
    const width = 430.0;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: SizedBox(
          width: width,
          child: ClipRect(
            child: MediaQuery(data: media.copyWith(size: Size(width, media.size.height)), child: child),
          ),
        ),
      ),
    );
  }
}
