import 'package:flutter/material.dart' hide Badge;
import 'package:go_router/go_router.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../core/datetime_utils.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets.dart';
import '../../domain/trip.dart';
import 'trip_tile.dart';

class TripSuggestionCard extends StatelessWidget {
  final Trip trip;
  final bool showCountdown;

  const TripSuggestionCard(this.trip, {super.key, this.showCountdown = false});

  static const double cardWidth = 248;

  /// Grows with the user's text size, so large text is not cut off.
  static double heightFor(BuildContext context) => 40 + MediaQuery.textScalerOf(context).scale(112);

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final diff = trip.departure.difference(syriaNow());
    String? countdown;
    if (showCountdown && !diff.isNegative) {
      if (diff.inHours < 24) {
        countdown = l10n.t('passenger.inHours', {'hours': '${diff.inHours}'});
      } else {
        countdown = l10n.t('passenger.inDays', {'days': '${diff.inDays}'});
      }
    }

    return SizedBox(
      width: cardWidth,
      height: heightFor(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => context.push('/trip', extra: trip),
          child: Ink(
            decoration: tripCardDecoration(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Row(
                children: [
                  Container(
                    width: 78,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: dark
                            ? [
                                AppColors.primary.withValues(alpha: .95),
                                AppColors.deepPurple.withValues(alpha: .95)
                              ]
                            : AppGradients.hero.colors,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatHomeCardTime(trip.departure),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatHomeCardDate(trip.departure),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .88),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.directions_bus_filled_rounded,
                          color: Colors.white.withValues(alpha: .75),
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  trip.companyName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                              ),
                              if (trip.isOffer)
                                Badge(text: l10n.t('passenger.offerBadge'), color: AppColors.accent),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _CompactRoute(trip: trip),
                          const Spacer(),
                          Row(
                            children: [
                              if (countdown != null) ...[
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Badge(text: countdown, color: AppColors.primary),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(formatMoney(trip.finalPrice, l10n),
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                        ))),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactRoute extends StatelessWidget {
  final Trip trip;

  const _CompactRoute({required this.trip});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Row(
            children: [
              const Icon(Icons.trip_origin_rounded, size: 12, color: AppColors.primary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  trip.originName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 5, top: 2, bottom: 2),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                width: 2,
                height: 10,
                color: Theme.of(context).colorScheme.primary.withValues(alpha: .25),
              ),
            ),
          ),
          Row(
            children: [
              Icon(Icons.place_rounded, size: 12, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  trip.destinationName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      );
}
