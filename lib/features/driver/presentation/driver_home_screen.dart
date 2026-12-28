import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../core/datetime_utils.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import '../../booking/presentation/bookings_cubit.dart';
import '../../notifications/presentation/notifications_app_bar_button.dart';
import '../../search/domain/trip.dart';
import '../../search/presentation/widgets/trip_tile.dart';
import 'driver_trips_cubit.dart';

class DriverScreen extends StatelessWidget {
  const DriverScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(context.tr('driver.myTrips')),
          actions: [
            NotificationsAppBarButton(onPressed: () => context.push('/notifications')),
          ],
        ),
        body: BlocBuilder<DriverTripsCubit, BookingsState>(
          builder: (c, s) {
            final tripsCubit = c.read<DriverTripsCubit>();
            final active = tripsCubit.activeTrip;
            final upcoming = s.items
                .map((b) => b.trip)
                .whereType<Trip>()
                .where((t) => active == null || t.id != active.id)
                .toList();
            final grouped = _groupDriverTripsByDay(upcoming);
            return RefreshIndicator(
              onRefresh: tripsCubit.loadTrips,
              child: StateBox(
                loading: s.loading,
                error: s.error != null ? mapError(s.error!, L10n.of(c)) : null,
                onRetry: () => c.read<DriverTripsCubit>().loadTrips(),
                empty: s.items.isEmpty && active == null,
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (active != null) ...[
                      _ActiveTripCard(
                        trip: active,
                        onManifest: () => c.push('/driver/trip', extra: active),
                        onScan: () => c.push('/driver/scan', extra: active),
                      ),
                      if (grouped.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          c.tr('driver.upcomingTrips'),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                    for (final section in grouped) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, top: 4),
                        child: Text(
                          _driverTripDayLabel(c, section.day),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: Theme.of(c).colorScheme.primary,
                          ),
                        ),
                      ),
                      ...section.trips.map(
                        (trip) => TripTile(trip, onTap: () => c.push('/driver/trip', extra: trip)),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      );
}

List<({DateTime day, List<Trip> trips})> _groupDriverTripsByDay(List<Trip> trips) {
  final map = <DateTime, List<Trip>>{};
  for (final trip in trips) {
    final day = DateTime(trip.departure.year, trip.departure.month, trip.departure.day);
    (map[day] ??= []).add(trip);
  }
  final days = map.keys.toList()..sort();
  return [for (final day in days) (day: day, trips: map[day]!)];
}

String _driverTripDayLabel(BuildContext context, DateTime day) {
  final today = syriaToday();
  final tomorrow = today.add(const Duration(days: 1));
  final d = DateTime(day.year, day.month, day.day);
  if (d == today) return context.tr('passenger.quickToday');
  if (d == tomorrow) return context.tr('passenger.quickTomorrow');
  return formatSearchDate(day);
}

class _ActiveTripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onManifest;
  final VoidCallback onScan;

  const _ActiveTripCard({required this.trip, required this.onManifest, required this.onScan});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('driver.currentTrip'),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
              Badge(text: l10n.t('driver.activeTrip'), color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${trip.originName} ${l10n.t('common.routeArrow')} ${trip.destinationName}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(formatDateTime(trip.departure, l10n.languageCode)),
          const SizedBox(height: 6),
          Text(
            context.tr('driver.currentTripHint'),
            style:
                TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .6), fontSize: 13),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onScan,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(context.tr('driver.scanForTrip')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onManifest,
                  icon: const Icon(Icons.people),
                  label: Text(context.tr('driver.viewManifest')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
