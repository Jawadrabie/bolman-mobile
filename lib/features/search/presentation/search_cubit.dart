import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../domain/trip.dart';
import '../domain/trip_query.dart';
import '../domain/trip_repository.dart';

class SearchState extends Equatable {
  final bool loading;
  final List<City> cities;
  final List<Trip> results, offers, upcoming;
  final AppFailure? error;
  final String? lastFromId, lastToId, lastFromName, lastToName;
  final DateTime? lastTravelDate;
  final DayPart? dayPart;

  const SearchState({
    this.loading = false,
    this.cities = const [],
    this.results = const [],
    this.offers = const [],
    this.upcoming = const [],
    this.error,
    this.lastFromId,
    this.lastToId,
    this.lastFromName,
    this.lastToName,
    this.lastTravelDate,
    this.dayPart,
  });

  /// Results in the requested part of the day, or all of them when none match:
  /// a trip at another hour is more useful than an empty screen.
  List<Trip> get visibleResults {
    final part = dayPart;
    if (part == null) return results;
    final matching = results.where((t) => part.contains(t.departure)).toList();
    return matching.isEmpty ? results : matching;
  }

  bool get hasLastSearch => lastFromId != null && lastToId != null && lastTravelDate != null;

  SearchState c({
    bool? loading,
    List<City>? cities,
    List<Trip>? results,
    List<Trip>? offers,
    List<Trip>? upcoming,
    AppFailure? error,
    String? lastFromId,
    String? lastToId,
    String? lastFromName,
    String? lastToName,
    DateTime? lastTravelDate,
    DayPart? Function()? dayPart,
  }) =>
      SearchState(
        loading: loading ?? this.loading,
        cities: cities ?? this.cities,
        results: results ?? this.results,
        offers: offers ?? this.offers,
        upcoming: upcoming ?? this.upcoming,
        error: error,
        lastFromId: lastFromId ?? this.lastFromId,
        lastToId: lastToId ?? this.lastToId,
        lastFromName: lastFromName ?? this.lastFromName,
        lastToName: lastToName ?? this.lastToName,
        lastTravelDate: lastTravelDate ?? this.lastTravelDate,
        dayPart: dayPart == null ? this.dayPart : dayPart(),
      );

  @override
  List<Object?> get props => [
        loading,
        cities,
        results,
        offers,
        upcoming,
        error,
        lastFromId,
        lastToId,
        lastFromName,
        lastToName,
        lastTravelDate,
        dayPart
      ];
}

class SearchCubit extends SafeCubit<SearchState> {
  final CityRepository refs;
  final TripRepository trips;
  SearchCubit(this.refs, this.trips) : super(const SearchState());

  Future<void> init() async {
    if (isClosed) return;
    safeEmit(state.c(loading: true));
    try {
      final results = await Future.wait([refs.cities(), trips.upcoming(), trips.offers()]);
      final upcoming = results[1] as List<Trip>..sort((a, b) => a.departure.compareTo(b.departure));
      final offers = results[2] as List<Trip>..sort((a, b) => a.departure.compareTo(b.departure));
      safeEmit(state.c(
        loading: false,
        cities: results[0] as List<City>,
        upcoming: upcoming,
        offers: offers,
      ));
    } catch (e) {
      safeEmit(state.c(loading: false, error: AppFailure.from(e)));
    }
  }

  Future<void> search(
    String fromId,
    String toId,
    DateTime date, {
    String? fromName,
    String? toName,
    DayPart? dayPart,
  }) async {
    safeEmit(state.c(
      loading: true,
      results: [],
      error: null,
      lastFromId: fromId,
      lastToId: toId,
      lastFromName: fromName,
      lastToName: toName,
      lastTravelDate: date,
      dayPart: () => dayPart,
    ));
    try {
      safeEmit(state.c(loading: false, results: await trips.search(fromId, toId, date)));
    } catch (e) {
      safeEmit(state.c(loading: false, error: AppFailure.from(e)));
    }
  }

  Future<void> retryLastSearch() async {
    if (!state.hasLastSearch) return;
    await search(
      state.lastFromId!,
      state.lastToId!,
      state.lastTravelDate!,
      fromName: state.lastFromName,
      toName: state.lastToName,
      dayPart: state.dayPart,
    );
  }

  void showWholeDay() => safeEmit(state.c(dayPart: () => null));
}
