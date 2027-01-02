import 'dart:async';

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import '../../booking/domain/booking_args.dart';
import '../../booking/domain/booking_repository.dart';
import '../domain/trip.dart';
import '../domain/trip_repository.dart';
import '../domain/trip_segment.dart';
import 'trip_details_cubit.dart';
import 'widgets/trip_details_cards.dart';

class TripDetailsScreen extends StatelessWidget {
  final Trip trip;
  const TripDetailsScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => DetailsCubit(c.read())..load(trip.id),
        child: Scaffold(
          appBar: AppBar(
            title: Text(context.tr('passenger.tripDetails')),
            leading: const BackButton(),
          ),
          bottomNavigationBar: BlocBuilder<DetailsCubit, DetailsState>(
            builder: (c, s) {
              if (s.loading || s.error != null) return const SizedBox.shrink();
              final bookable = resolveTripSegment(trip, s.stops);
              if (!bookable.hasSegment && s.stops.isEmpty) {
                return const SizedBox.shrink();
              }
              return SafeArea(
                minimum: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      c.tr('passenger.bookingCtaHint'),
                      textAlign: TextAlign.center,
                      style: Theme.of(c).textTheme.bodySmall?.copyWith(
                            color: Theme.of(c).colorScheme.onSurface.withValues(alpha: .55),
                          ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () async {
                        var resolved = resolveTripSegment(trip, s.stops);
                        if (!resolved.hasSegment) {
                          resolved = await c.read<TripRepository>().ensureSegment(trip);
                        }
                        if (!c.mounted) return;
                        if (!resolved.hasSegment) {
                          ScaffoldMessenger.of(c).showSnackBar(
                            SnackBar(content: Text(c.tr('passenger.segmentUnknown'))),
                          );
                          return;
                        }
                        unawaited(c.push('/seats', extra: SeatsArgs(resolved)));
                      },
                      child: Text(c.tr('passenger.startBooking')),
                    ),
                  ],
                ),
              );
            },
          ),
          body: BlocBuilder<DetailsCubit, DetailsState>(
            builder: (c, s) => StateBox(
              loading: s.loading,
              error: s.error != null ? mapError(s.error!, L10n.of(c)) : null,
              onRetry: () => c.read<DetailsCubit>().load(trip.id),
              child: AnimationLimiter(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                  children: [
                    const AnimationConfiguration.staggeredList(
                      position: 0,
                      duration: Duration(milliseconds: 340),
                      child: FadeInAnimation(
                        child: SizedBox.shrink(),
                      ),
                    ),
                    _TripHero(trip: trip),
                    const SizedBox(height: 14),
                    TripScheduleCard(trip: trip),
                    if (s.stops.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      TripRouteCard(trip: trip, stops: s.stops),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _TripHero extends StatelessWidget {
  final Trip trip;
  const _TripHero({required this.trip});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: AppGradients.hero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Hero(
                  tag: 'trip-${trip.id}-company',
                  child: Material(
                    color: Colors.transparent,
                    child: Text(
                      trip.companyName,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                    ),
                  ),
                ),
              ),
              if (trip.isOffer) Badge(text: l10n.t('passenger.offerBadge'), color: AppColors.accent),
            ],
          ),
          if (trip.isOffer && trip.offerTitle != null && trip.offerTitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              trip.offerTitle!,
              style: TextStyle(color: Colors.white.withValues(alpha: .85), fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),
          Hero(
            tag: 'trip-${trip.id}-route',
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.trip_origin, color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          trip.originName,
                          style:
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 9, top: 4, bottom: 4),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(width: 2, height: 20, color: Colors.white24),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.place_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          trip.destinationName,
                          style:
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('passenger.ticketPrice'),
                      style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    if (trip.isOffer && trip.offerPrice != null && trip.offerPrice! < trip.price) ...[
                      Text(
                        formatMoney(trip.price, l10n),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .6),
                          decoration: TextDecoration.lineThrough,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      formatMoney(trip.finalPrice, l10n),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 26),
                    ),
                    const SizedBox(height: 6),
                    FutureBuilder<double?>(
                      future: context.read<BookingRepository>().companyAverageRating(trip.companyId),
                      builder: (context, snapshot) {
                        final avg = snapshot.data;
                        final label = avg == null
                            ? '${l10n.t('passenger.companyRating')}: ${l10n.t('passenger.noRatingYet')}'
                            : '${l10n.t('passenger.companyRating')}: ${avg.toStringAsFixed(1)}';
                        return Row(
                          children: [
                            const Icon(Icons.star_rounded, color: AppColors.accent, size: 18),
                            const SizedBox(width: 4),
                            Expanded(
                                child: Text(
                              label,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: .88), fontWeight: FontWeight.w700),
                            )),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (trip.availableSeats != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${trip.availableSeats}',
                        style:
                            const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22),
                      ),
                      Text(
                        l10n.t('passenger.seatsLeft'),
                        style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 11),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
