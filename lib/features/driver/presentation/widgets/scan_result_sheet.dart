import 'package:flutter/material.dart' hide Badge;

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../core/app_failure.dart';
import '../../../search/domain/trip.dart';
import '../../../tickets/domain/ticket.dart';

class ScanResultSheet extends StatelessWidget {
  final ScanResult result;
  final Trip? scanTrip;
  final VoidCallback onContinue;
  final VoidCallback? onManifest;

  const ScanResultSheet({
    super.key,
    required this.result,
    required this.scanTrip,
    required this.onContinue,
    this.onManifest,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final visual = _scanVisual(result, l10n);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: dark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: visual.color.withValues(alpha: .25)),
          boxShadow: [
            BoxShadow(color: visual.color.withValues(alpha: .15), blurRadius: 24, offset: const Offset(0, 8)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: theme.dividerColor.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [visual.color.withValues(alpha: .22), visual.color.withValues(alpha: .04)],
                  ),
                  border: Border.all(color: visual.color.withValues(alpha: .35)),
                ),
                child: Icon(visual.icon, size: 40, color: visual.color),
              ),
              const SizedBox(height: 16),
              Text(
                visual.title,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                result.message.isNotEmpty ? result.message : visual.body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: .7),
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              if (result.passengerName != null && result.passengerName!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '${l10n.t('driver.scanPassenger')}: ${result.passengerName}',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _ScanInfoChip(
                    icon: Icons.confirmation_number_outlined,
                    label:
                        '${l10n.t('driver.scanType')}: ${result.ticketType == 'group' ? l10n.t('ticketMode.group') : l10n.t('ticketMode.individual')}',
                  ),
                  if (result.passengerCount > 0)
                    _ScanInfoChip(
                      icon: Icons.people_outline,
                      label: '${l10n.t('driver.scanPassengers')}: ${result.passengerCount}',
                    ),
                  _ScanInfoChip(
                    icon: Icons.info_outline,
                    label: l10n.status(result.scanResult),
                  ),
                ],
              ),
              if (result.ticketType == 'group' && result.valid) ...[
                const SizedBox(height: 10),
                Text(
                  l10n.t('driver.groupScanHint'),
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: .55)),
                  textAlign: TextAlign.center,
                ),
              ],
              if (result.ticketType == 'individual' && result.valid) ...[
                const SizedBox(height: 10),
                Text(
                  l10n.t('driver.individualScanHint'),
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: .55)),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 20),
              if (result.valid && onManifest != null) ...[
                FilledButton.icon(
                  onPressed: onManifest,
                  icon: const Icon(Icons.people),
                  label: Text(l10n.t('driver.openManifestAfterScan')),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                onPressed: onContinue,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: Text(l10n.t(result.valid ? 'driver.scanContinue' : 'common.close')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ScanInfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: .6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: .4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

({IconData icon, Color color, String title, String body}) _scanVisual(ScanResult r, L10n l10n) {
  final failure = r.failure;
  if (failure != null) {
    // Offline is not the same as invalid: the passenger may hold a good ticket.
    return (
      icon: Icons.wifi_off_rounded,
      color: AppColors.warning,
      title: l10n.t('driver.scanNotCheckedTitle'),
      body: l10n.t(failure == AppFailure.network ? 'driver.scanOffline' : failure.messageKey),
    );
  }
  switch (r.scanResult) {
    case 'valid':
      return (
        icon: Icons.check_circle_rounded,
        color: const Color(0xFF34D399),
        title: l10n.t('driver.scanSuccessTitle'),
        body: l10n.t('driver.scanSuccessBody'),
      );
    case 'already_boarded':
      return (
        icon: Icons.history_rounded,
        color: AppColors.warning,
        title: l10n.t('driver.scanAlreadyUsedTitle'),
        body: l10n.t('driver.scanAlreadyUsedBody'),
      );
    case 'cancelled':
      return (
        icon: Icons.block_rounded,
        color: AppColors.danger,
        title: l10n.t('driver.scanCancelledTitle'),
        body: l10n.t('driver.scanCancelledBody'),
      );
    default:
      return (
        icon: Icons.error_outline_rounded,
        color: AppColors.danger,
        title: l10n.t('driver.scanInvalidTitle'),
        body: l10n.t('driver.scanRejectedTitle'),
      );
  }
}
