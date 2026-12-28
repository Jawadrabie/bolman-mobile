import 'package:flutter/material.dart' hide Badge;

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets.dart';
import '../../domain/driver_manifest_row.dart';

class ManifestPassengerCard extends StatelessWidget {
  final DriverManifestRow row;

  const ManifestPassengerCard({super.key, required this.row});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final boarded = row.ticketStatus == 'boarded' || row.ticketStatus == 'completed';
    final phone = row.passengerPhone;
    final nationalId = row.nationalId;

    return Container(
      decoration: BoxDecoration(
        color: dark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: boarded
              ? const Color(0xFF34D399).withValues(alpha: .45)
              : theme.dividerColor.withValues(alpha: .45),
        ),
        boxShadow: AppShadows.subtle(boarded ? const Color(0xFF34D399) : AppColors.primary),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: boarded ? .18 : .1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  context.tr('driver.seatLabel'),
                  style: TextStyle(
                      fontSize: 9,
                      color: theme.colorScheme.onSurface.withValues(alpha: .55),
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${row.seatNumber ?? '—'}',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: theme.colorScheme.primary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(row.passengerName,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                    if (boarded) const Icon(Icons.check_circle_rounded, color: Color(0xFF34D399), size: 20),
                  ],
                ),
                const SizedBox(height: 8),
                _ManifestInfoRow(
                  icon: Icons.phone_outlined,
                  label: context.tr('passenger.phone'),
                  value: phone ?? '—',
                ),
                const SizedBox(height: 4),
                _ManifestInfoRow(
                  icon: Icons.badge_outlined,
                  label: context.tr('passenger.nationalId'),
                  value: nationalId ?? '—',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusBadge(row.ticketStatus),
                    if (row.boardedAt != null)
                      Text(
                        formatDateTime(row.boardedAt!, l10n.languageCode),
                        style: TextStyle(
                            fontSize: 11, color: theme.colorScheme.onSurface.withValues(alpha: .55)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManifestInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ManifestInfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: theme.colorScheme.primary.withValues(alpha: .75)),
        const SizedBox(width: 6),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: .55), fontWeight: FontWeight.w600),
                ),
                TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
