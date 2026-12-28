import 'package:flutter/material.dart' hide Badge;

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets.dart';
import '../../../search/domain/trip.dart';

class ManifestTripHeader extends StatelessWidget {
  final Trip trip;
  final int boardedCount;
  final int totalPassengers;
  final bool canComplete;
  final bool completing;
  final VoidCallback onScan;
  final VoidCallback? onComplete;

  const ManifestTripHeader({
    super.key,
    required this.trip,
    required this.boardedCount,
    required this.totalPassengers,
    required this.canComplete,
    required this.completing,
    required this.onScan,
    this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final progress = totalPassengers == 0 ? 0.0 : boardedCount / totalPassengers;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: dark
              ? [AppColors.primary.withValues(alpha: .18), AppColors.deepPurple.withValues(alpha: .12)]
              : [AppColors.softAccent, Colors.white],
        ),
        border: Border.all(color: AppColors.primary.withValues(alpha: dark ? .28 : .18)),
        boxShadow: AppShadows.subtle(AppColors.primary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (trip.status == 'active')
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Badge(text: l10n.t('driver.activeTrip'), color: AppColors.primary),
                  ),
                const Spacer(),
                if (trip.busNumber != null && trip.busNumber!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(alpha: .7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: theme.dividerColor.withValues(alpha: .35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions_bus_outlined, size: 14, color: theme.colorScheme.primary),
                        const SizedBox(width: 4),
                        Text(trip.busNumber!,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _ManifestCityLabel(name: trip.originName, alignEnd: true),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradients.hero,
                      boxShadow: AppShadows.subtle(AppColors.primary),
                    ),
                    child: Center(
                      child: Text(
                        l10n.t('common.routeArrow'),
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: .95),
                            fontWeight: FontWeight.w900,
                            fontSize: 16),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _ManifestCityLabel(name: trip.destinationName, alignEnd: false),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              formatDateTime(trip.departure, l10n.languageCode),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: .65),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (totalPassengers > 0) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: theme.colorScheme.primary.withValues(alpha: .12),
                        color: const Color(0xFF34D399),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr('driver.boardedCount', {
                      'boarded': '$boardedCount',
                      'total': '$totalPassengers',
                    }),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: onScan,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(context.tr('driver.scanForTrip')),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: AppColors.primary,
                    ),
                  ),
                ),
                if (canComplete && onComplete != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: completing ? null : onComplete,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: theme.colorScheme.onSurface.withValues(alpha: .25)),
                      ),
                      child: completing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              context.tr('driver.completeTrip'),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ManifestCityLabel extends StatelessWidget {
  final String name;
  final bool alignEnd;

  const _ManifestCityLabel({required this.name, required this.alignEnd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.location_on_outlined,
          size: 16,
          color: theme.colorScheme.primary.withValues(alpha: .8),
        ),
        const SizedBox(height: 4),
        Text(
          name,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
      ],
    );
  }
}
