import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../shared/formatters.dart';
import '../../domain/trip.dart';

class OfferBanner extends StatelessWidget {
  final Trip trip;

  const OfferBanner({super.key, required this.trip});

  int? get _discountPercent {
    if (trip.offerPrice == null || trip.offerPrice! >= trip.price || trip.price <= 0) return null;
    return ((1 - trip.offerPrice! / trip.price) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final discount = _discountPercent;
    final hasDiscount = trip.isOffer && trip.offerPrice != null && trip.offerPrice! < trip.price;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () => context.push('/trip', extra: trip),
        child: Ink(
          height: 128,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            gradient: AppGradients.offer,
            boxShadow: AppShadows.medium(AppColors.deepPurple),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Stack(
              children: [
                Positioned(
                  top: -28,
                  right: -20,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: .10),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -18,
                  left: -12,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: .06),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.local_offer_rounded, color: Colors.white, size: 13),
                                const SizedBox(width: 4),
                                Text(
                                  context.tr('passenger.offerBadge'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (discount != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text(
                                '-$discount%',
                                style: const TextStyle(
                                  color: AppColors.deepPurple,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                          const Spacer(),
                          Icon(Icons.arrow_forward_ios_rounded,
                              size: 13, color: Colors.white.withValues(alpha: .8)),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        '${trip.originName} ${context.tr('common.routeArrow')} ${trip.destinationName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      if (trip.offerTitle != null && trip.offerTitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          trip.offerTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.business_rounded, size: 12, color: Colors.white.withValues(alpha: .75)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              trip.companyName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .85),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            formatHomeCardDateTime(trip.departure),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .8),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (hasDiscount)
                            Text(
                              formatMoney(trip.price, l10n),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .6),
                                decoration: TextDecoration.lineThrough,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (hasDiscount) const SizedBox(width: 5),
                          Text(
                            formatMoney(trip.finalPrice, l10n),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
