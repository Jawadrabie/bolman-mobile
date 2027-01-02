import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../core/datetime_utils.dart';
import '../../../shared/formatters.dart';
import '../../../shared/offline_note.dart';
import '../../../shared/state_box.dart';
import '../domain/booking.dart';
import 'bookings_cubit.dart';
import 'widgets/booking_card.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

enum BookingsPeriod { all, past, current, future }

bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

List<BookingSummary> _filterByPeriod(List<BookingSummary> items, BookingsPeriod period) {
  if (period == BookingsPeriod.all) return items;
  final now = syriaNow();
  return items.where((e) {
    final departure = e.trip?.departure;
    if (departure == null) return period == BookingsPeriod.current;
    switch (period) {
      case BookingsPeriod.past:
        return departure.isBefore(now) && !_isSameDay(departure, now);
      case BookingsPeriod.current:
        return _isSameDay(departure, now);
      case BookingsPeriod.future:
        return departure.isAfter(now) && !_isSameDay(departure, now);
      case BookingsPeriod.all:
        return true;
    }
  }).toList();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  BookingsPeriod _period = BookingsPeriod.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BookingsCubit>().load();
    });
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(context.tr('passenger.myBookings')),
            bottom: TabBar(
              isScrollable: true,
              tabs: [
                Tab(text: context.tr('passenger.filterAll')),
                Tab(text: context.tr('passenger.filterActive')),
                Tab(text: context.tr('passenger.filterCompleted')),
                Tab(text: context.tr('passenger.filterCancelled')),
              ],
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _PeriodChip(
                        label: context.tr('passenger.periodAll'),
                        selected: _period == BookingsPeriod.all,
                        onTap: () => setState(() => _period = BookingsPeriod.all),
                      ),
                      const SizedBox(width: 8),
                      _PeriodChip(
                        label: context.tr('passenger.periodPast'),
                        selected: _period == BookingsPeriod.past,
                        onTap: () => setState(() => _period = BookingsPeriod.past),
                      ),
                      const SizedBox(width: 8),
                      _PeriodChip(
                        label: context.tr('passenger.periodCurrent'),
                        selected: _period == BookingsPeriod.current,
                        onTap: () => setState(() => _period = BookingsPeriod.current),
                      ),
                      const SizedBox(width: 8),
                      _PeriodChip(
                        label: context.tr('passenger.periodFuture'),
                        selected: _period == BookingsPeriod.future,
                        onTap: () => setState(() => _period = BookingsPeriod.future),
                      ),
                    ],
                  ),
                ),
              ),
              BlocBuilder<BookingsCubit, BookingsState>(
                builder: (_, s) =>
                    s.savedAt == null ? const SizedBox.shrink() : OfflineNote(savedAt: s.savedAt!),
              ),
              Expanded(
                child: BlocBuilder<BookingsCubit, BookingsState>(
                  builder: (c, s) {
                    final items = _filterByPeriod(s.items, _period);
                    return RefreshIndicator(
                      onRefresh: () => c.read<BookingsCubit>().load(),
                      child: StateBox(
                        loading: s.loading,
                        error: s.error != null && s.items.isEmpty ? mapError(s.error!, L10n.of(c)) : null,
                        onRetry: () => c.read<BookingsCubit>().load(),
                        empty: items.isEmpty,
                        assetName: 'assets/images/empty_trips.svg',
                        child: TabBarView(
                          children: [
                            _BookingsList(items: items),
                            _BookingsList(
                              items: items.where((e) => isActiveBookingStatus(e.status)).toList(),
                              emptyMessage: context.tr('passenger.noActiveBookings'),
                            ),
                            _BookingsList(
                              items: items.where((e) => e.status == 'completed').toList(),
                              emptyMessage: context.tr('passenger.noCompletedBookings'),
                            ),
                            _BookingsList(
                              items: items.where((e) => e.status == 'cancelled').toList(),
                              emptyMessage: context.tr('passenger.noCancelledBookings'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
      );
}

class _BookingsList extends StatelessWidget {
  final List<BookingSummary> items;
  final String? emptyMessage;

  const _BookingsList({required this.items, this.emptyMessage});

  List<BookingSummary> get _oldestFirst => [...items]..sort(
      (a, b) => (a.trip?.departure ?? a.createdAt).compareTo(b.trip?.departure ?? b.createdAt),
    );

  @override
  Widget build(BuildContext context) {
    final sorted = _oldestFirst;
    if (sorted.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.42,
            child: StateBox(
              loading: false,
              empty: true,
              emptyMessage: emptyMessage ?? context.tr('common.noData'),
              assetName: 'assets/images/empty_trips.svg',
              child: const SizedBox.shrink(),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xl),
      physics: const AlwaysScrollableScrollPhysics(),
      children: sorted
          .map(
            (b) => BookingCard(
              booking: b,
              onRate: b.status == 'completed' && b.rating == null
                  ? () async {
                      final stars = await pickRating(context);
                      if (stars != null && context.mounted) {
                        await context.read<BookingsCubit>().rate(b.id, stars);
                      }
                    }
                  : null,
            ),
          )
          .toList(),
    );
  }
}
