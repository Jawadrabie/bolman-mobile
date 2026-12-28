import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import 'search_cubit.dart';
import 'widgets/trip_tile.dart';

class UpcomingTripsScreen extends StatelessWidget {
  const UpcomingTripsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
                return;
              }
              context.go('/home');
            },
          ),
          title: Text(context.tr('passenger.allNearestTrips')),
        ),
        body: BlocBuilder<SearchCubit, SearchState>(
          builder: (c, s) {
            if (s.loading && s.upcoming.isEmpty) {
              return const StateBox(loading: true, child: SizedBox.shrink());
            }
            if (s.error != null) {
              return StateBox(
                loading: false,
                error: mapError(s.error!, L10n.of(c)),
                onRetry: () => c.read<SearchCubit>().init(),
                child: const SizedBox.shrink(),
              );
            }
            if (s.upcoming.isEmpty) {
              return RefreshIndicator(
                onRefresh: () => c.read<SearchCubit>().init(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(c).size.height * 0.42,
                      child: StateBox(
                        loading: false,
                        empty: true,
                        emptyTitle: c.tr('passenger.noUpcomingTrips'),
                        emptyMessage: c.tr('passenger.noUpcomingTripsHint'),
                        assetName: 'assets/images/empty_trips.svg',
                        child: const SizedBox.shrink(),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => context.go('/home'),
                      icon: const Icon(Icons.search_rounded),
                      label: Text(c.tr('passenger.backToSearch')),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () => c.read<SearchCubit>().init(),
              child: AnimationLimiter(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: sortTripsByDeparture(s.upcoming).asMap().entries.map((entry) {
                    final i = entry.key;
                    final trip = entry.value;
                    return AnimatedListItem(
                      index: i,
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: TripTile(trip),
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      );
}
