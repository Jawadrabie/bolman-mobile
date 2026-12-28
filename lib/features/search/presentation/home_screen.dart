import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../core/datetime_utils.dart';
import '../../../shared/animations/home_hero_banner.dart';
import '../../../shared/cards.dart';
import '../../../shared/city_picker.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../notifications/presentation/notifications_app_bar_button.dart';
import '../../profile/presentation/user_avatar.dart';
import '../domain/trip.dart';
import '../domain/trip_query.dart';
import '../domain/trip_query_interpreter.dart';
import 'search_cubit.dart';
import 'widgets/offer_banner.dart';
import 'widgets/search_form.dart';
import 'widgets/smart_search_field.dart';
import 'widgets/trip_suggestion_card.dart';
import 'widgets/trip_tile.dart';

const _upcomingHomePreview = 8;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Home();
}

class _Home extends StatefulWidget {
  const _Home();

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  City? from, to;
  DateTime date = DateTime.now().add(const Duration(days: 1));
  bool _hydratedFromCubit = false;

  City? _cityById(List<City> cities, String? id) {
    if (id == null) return null;
    for (final city in cities) {
      if (city.id == id) return city;
    }
    return null;
  }

  void _hydrateFromSearchCubit(SearchState s) {
    if (_hydratedFromCubit || !s.hasLastSearch || s.cities.isEmpty) return;
    final fromCity = _cityById(s.cities, s.lastFromId);
    final toCity = _cityById(s.cities, s.lastToId);
    if (fromCity == null || toCity == null) return;
    _hydratedFromCubit = true;
    setState(() {
      from = fromCity;
      to = toCity;
      date = s.lastTravelDate!;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _hydrateFromSearchCubit(context.read<SearchCubit>().state);
    });
  }

  /// Fills the form from free text and searches when the route is complete.
  Future<bool> _smartSearch(BuildContext context, String text) async {
    final cubit = context.read<SearchCubit>();
    final cities = cubit.state.cities;
    final query =
        await context.read<TripQueryInterpreter>().interpret(text, cities: cities, today: syriaToday());
    if (!context.mounted) return true;
    if (query.isEmpty) return false;
    setState(() {
      from = _cityById(cities, query.fromCityId) ?? from;
      to = _cityById(cities, query.toCityId) ?? to;
      date = query.date ?? date;
    });
    if (query.hasRoute) await _search(context, dayPart: query.dayPart);
    return true;
  }

  Future<void> _search(BuildContext context, {DayPart? dayPart}) async {
    await context
        .read<SearchCubit>()
        .search(from!.id, to!.id, date, fromName: from!.name, toName: to!.name, dayPart: dayPart);
    if (context.mounted) unawaited(context.push('/results'));
  }

  int? _activeQuickDateMode() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(date.year, date.month, date.day);
    if (selected == today) return 0;
    if (selected == today.add(const Duration(days: 1))) return 1;
    final weekday = now.weekday;
    final daysToWeekend = weekday >= DateTime.friday ? 0 : DateTime.friday - weekday;
    if (selected == today.add(Duration(days: daysToWeekend))) return 2;
    return null;
  }

  Future<void> _quickDate(BuildContext context, int mode) async {
    final now = DateTime.now();
    if (mode == 0) {
      setState(() => date = DateTime(now.year, now.month, now.day));
      return;
    }
    if (mode == 1) {
      setState(() => date = DateTime(now.year, now.month, now.day).add(const Duration(days: 1)));
      return;
    }
    final weekday = now.weekday;
    final daysToWeekend = weekday >= DateTime.friday ? 0 : DateTime.friday - weekday;
    setState(() => date = DateTime(now.year, now.month, now.day).add(Duration(days: daysToWeekend)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          centerTitle: false,
          leadingWidth: 60,
          leading: BlocBuilder<AuthCubit, AuthState>(
            buildWhen: (prev, next) => prev.profile != next.profile,
            // Center, not just Padding: AppBar.leading is given a *tight* height
            // equal to the whole toolbar (see NavigationToolbar), and a tight
            // constraint stretches a fixed-size SizedBox to fill it — squashing
            // the avatar into an oval. Center loosens that constraint first.
            builder: (context, auth) => Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
                child: UserAvatar(
                  profile: auth.profile,
                  size: 38,
                  onTap: () => context.go('/profile'),
                ),
              ),
            ),
          ),
          title: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, auth) {
              final name = auth.profile?.fullName.trim();
              final theme = Theme.of(context);
              if (name == null || name.isEmpty) {
                return Text(context.tr('passenger.welcome'));
              }
              return Text.rich(
                TextSpan(
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  children: [
                    TextSpan(text: '${context.tr('passenger.welcome')} '),
                    TextSpan(
                      text: name,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              );
            },
          ),
          actions: [
            NotificationsAppBarButton(onPressed: () => context.push('/notifications')),
          ],
        ),
        body: BlocConsumer<SearchCubit, SearchState>(
          listenWhen: (prev, next) => !_hydratedFromCubit && next.hasLastSearch && next.cities.isNotEmpty,
          listener: (c, s) => _hydrateFromSearchCubit(s),
          builder: (c, s) => StateBox(
            loading: s.loading && s.cities.isEmpty,
            error: s.error != null ? mapError(s.error!, L10n.of(c)) : null,
            onRetry: () => c.read<SearchCubit>().init(),
            child: RefreshIndicator(
              onRefresh: () => c.read<SearchCubit>().init(),
              child: AnimationLimiter(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    AnimatedAppCard(
                      index: 0,
                      padding: EdgeInsets.zero,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          HomeHeroBanner(
                            title: c.tr('passenger.heroTitle'),
                            typewriterPhrases: [
                              c.tr('passenger.heroPhrase1'),
                              c.tr('passenger.heroPhrase2'),
                              c.tr('passenger.heroPhrase3'),
                            ],
                            marqueeItems: s.cities.map((city) => city.name).take(18).toList(),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Column(children: [
                              SmartSearchField(onSubmit: (text) => _smartSearch(c, text)),
                              const SizedBox(height: AppSpacing.md),
                              SearchForm(
                                from: from,
                                to: to,
                                date: date,
                                activeQuickDate: _activeQuickDateMode(),
                                loading: s.loading && s.cities.isNotEmpty,
                                onFromTap: () async {
                                  final picked = await showCityPickerBottomSheet(
                                    c,
                                    title: c.tr('passenger.pickCity'),
                                    cities: s.cities,
                                    selected: from,
                                  );
                                  if (picked != null) setState(() => from = picked);
                                },
                                onToTap: () async {
                                  final picked = await showCityPickerBottomSheet(
                                    c,
                                    title: c.tr('passenger.pickCity'),
                                    cities: s.cities,
                                    selected: to,
                                  );
                                  if (picked != null) setState(() => to = picked);
                                },
                                onSwap: from == null || to == null
                                    ? null
                                    : () => setState(() {
                                          final tmp = from;
                                          from = to;
                                          to = tmp;
                                        }),
                                onQuickDate: (mode) => _quickDate(c, mode),
                                onPickDate: () async {
                                  final d = await showDatePicker(
                                    context: c,
                                    locale: const Locale('en'),
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now().add(const Duration(days: 90)),
                                    initialDate: date,
                                  );
                                  if (d != null) setState(() => date = d);
                                },
                                onSearch: from == null || to == null || (s.loading && s.cities.isNotEmpty)
                                    ? null
                                    : from!.id == to!.id
                                        ? () => showAppSnack(c, c.tr('passenger.differentCities'),
                                            type: AppSnackType.error)
                                        : () => _search(c),
                              ),
                            ]),
                          ),
                        ],
                      ),
                    ),
                    if (s.upcoming.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.tr('passenger.nearestTrips'),
                              style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ),
                          TextButton(
                            onPressed: () => c.push('/upcoming'),
                            child: Text(c.tr('passenger.viewAllNearestTrips')),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Builder(
                        builder: (context) {
                          final nearest =
                              sortTripsByDeparture(s.upcoming).take(_upcomingHomePreview).toList();
                          return SizedBox(
                            height: TripSuggestionCard.heightFor(context),
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: nearest.length,
                              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
                              itemBuilder: (_, i) => TripSuggestionCard(nearest[i], showCountdown: true),
                            ),
                          );
                        },
                      ),
                    ],
                    if (s.offers.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        c.tr('passenger.offerForYou'),
                        style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...s.offers.asMap().entries.map((entry) {
                        final i = entry.key;
                        final trip = entry.value;
                        return AnimatedListItem(
                          index: i + 1,
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: OfferBanner(trip: trip),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
