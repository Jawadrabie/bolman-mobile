import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/animations/segment_bar.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../domain/trip_sort.dart';
import 'search_cubit.dart';
import 'widgets/trip_tile.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/home');
  }

  String? _searchSummary(BuildContext context, SearchState s) {
    if (!s.hasLastSearch || s.lastFromName == null || s.lastToName == null) return null;
    return context.tr('passenger.searchSummary', {
      'from': s.lastFromName!,
      'to': s.lastToName!,
      'arrow': context.tr('common.routeArrow'),
      'date': formatSearchDate(s.lastTravelDate!),
    });
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SearchCubit, SearchState>(
        builder: (c, s) {
          final summary = _searchSummary(c, s);
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => _back(c),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('passenger.searchResults')),
                  if (summary != null)
                    Text(
                      summary,
                      style: Theme.of(c).textTheme.bodySmall?.copyWith(
                            color: Theme.of(c).colorScheme.onSurface.withValues(alpha: .65),
                          ),
                    ),
                ],
              ),
            ),
            body: _ResultsBody(state: s, onBack: () => _back(c)),
          );
        },
      );
}

class _ResultsBody extends StatefulWidget {
  final SearchState state;
  final VoidCallback onBack;

  const _ResultsBody({required this.state, required this.onBack});

  @override
  State<_ResultsBody> createState() => _ResultsBodyState();
}

class _ResultsBodyState extends State<_ResultsBody> {
  TripSortMode _sortMode = TripSortMode.soonest;

  SearchState get state => widget.state;

  Future<void> _refresh(BuildContext context) async {
    final cubit = context.read<SearchCubit>();
    if (state.hasLastSearch) {
      await cubit.retryLastSearch();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (state.loading && state.results.isEmpty) {
      return const StateBox(loading: true, child: SizedBox.shrink());
    }
    if (state.error != null) {
      return RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.55,
              child: StateBox(
                loading: false,
                error: mapError(state.error!, L10n.of(context)),
                child: const SizedBox.shrink(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: _SearchResultActions(state: state, onBack: widget.onBack, showRetry: true),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      );
    }
    if (state.results.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.42,
              child: StateBox(
                loading: false,
                empty: true,
                emptyTitle: context.tr('passenger.noSearchResults'),
                emptyMessage: context.tr('passenger.noSearchResultsHint'),
                assetName: 'assets/images/empty_trips.svg',
                child: const SizedBox.shrink(),
              ),
            ),
            _SearchResultActions(state: state, onBack: widget.onBack, showRetry: true),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      );
    }

    final sorted = applyTripSort(state.visibleResults, _sortMode);
    final bestPriceId = cheapestTripId(state.visibleResults);

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: AnimationLimiter(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            AnimatedSegmentBar<TripSortMode>(
              options: [
                SegmentOption(
                  value: TripSortMode.cheapest,
                  label: context.tr('passenger.sortCheapest'),
                  icon: Icons.sell_outlined,
                ),
                SegmentOption(
                  value: TripSortMode.soonest,
                  label: context.tr('passenger.sortSoonest'),
                  icon: Icons.schedule_rounded,
                ),
              ],
              selected: _sortMode,
              onChanged: (mode) => setState(() => _sortMode = mode),
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.visibleResults.length < state.results.length)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: InputChip(
                  label: Text(context.tr('dayPart.${state.dayPart!.name}')),
                  onDeleted: () => context.read<SearchCubit>().showWholeDay(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                context.tr('passenger.resultsCount', {'count': '${sorted.length}'}),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 340),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, .03), end: Offset.zero).animate(animation),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey(_sortMode),
                children: sorted.asMap().entries.map((entry) {
                  final i = entry.key;
                  final trip = entry.value;
                  return AnimatedListItem(
                    index: i,
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: TripTile(
                      trip,
                      highlightBestPrice: bestPriceId != null && trip.id == bestPriceId,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResultActions extends StatelessWidget {
  final SearchState state;
  final VoidCallback onBack;
  final bool showRetry;

  const _SearchResultActions({
    required this.state,
    required this.onBack,
    this.showRetry = false,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.edit_location_alt_outlined),
            label: Text(context.tr('passenger.modifySearch')),
          ),
          if (showRetry && state.hasLastSearch) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: state.loading ? null : () => context.read<SearchCubit>().retryLastSearch(),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.tr('passenger.searchAgain')),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => context.push('/upcoming'),
            child: Text(context.tr('passenger.viewAllNearestTrips')),
          ),
        ],
      );
}
