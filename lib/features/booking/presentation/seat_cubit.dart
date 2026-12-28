import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../domain/booking_repository.dart';
import '../domain/booking_rules.dart';
import '../domain/seat_status.dart';

class SeatState extends Equatable {
  final bool loading;
  final List<SeatStatus> seats;
  final Set<String> selected;

  /// The seat map could not be loaded.
  final AppFailure? error;

  /// The seats could not be held. The refreshed map stays on screen.
  final AppFailure? lockFailure;
  final DateTime? heldUntil;

  const SeatState({
    this.loading = false,
    this.seats = const [],
    this.selected = const {},
    this.error,
    this.lockFailure,
    this.heldUntil,
  });

  SeatState c({
    bool? loading,
    List<SeatStatus>? seats,
    Set<String>? selected,
    AppFailure? error,
    AppFailure? lockFailure,
    DateTime? heldUntil,
  }) =>
      SeatState(
        loading: loading ?? this.loading,
        seats: seats ?? this.seats,
        selected: selected ?? this.selected,
        error: error,
        lockFailure: lockFailure,
        heldUntil: heldUntil,
      );

  List<SeatStatus> get selectedSeats => seats.where((e) => selected.contains(e.id)).toList();

  @override
  List<Object?> get props => [loading, seats, selected, error, lockFailure, heldUntil];
}

class SeatCubit extends SafeCubit<SeatState> {
  final SeatRepository r;
  final DateTime Function() _now;
  SeatCubit(this.r, {DateTime Function() now = DateTime.now})
      : _now = now,
        super(const SeatState());

  Future<void> load(String trip, String from, String to, {List<String> currentSeatIds = const []}) async {
    safeEmit(state.c(loading: true));
    try {
      final seats = [
        for (final seat in await r.status(trip, from, to))
          // Seats of the booking being modified are booked, but by this user.
          if (currentSeatIds.contains(seat.id))
            SeatStatus(id: seat.id, number: seat.number, column: seat.column, status: 'available')
          else
            seat,
      ];
      final selected = {
        for (final s in seats)
          if (s.isOwnLock) s.id,
        ...currentSeatIds,
      };
      safeEmit(state.c(loading: false, seats: seats, selected: selected));
    } catch (e) {
      safeEmit(state.c(loading: false, error: AppFailure.from(e)));
    }
  }

  void toggle(SeatStatus s, {int max = BookingRules.maxSeatsPerBooking}) {
    if (!s.selectable) return;
    final next = {...state.selected};
    if (!next.remove(s.id) && next.length < max) next.add(s.id);
    safeEmit(state.c(selected: next));
  }

  Future<bool> lock(String trip, String from, String to) async {
    if (state.loading) return false;
    // Back from the next screen with the same seats: they are still held, and
    // the server refuses to lock a locked seat, even for its owner.
    if (state.heldUntil?.isAfter(_now()) ?? false) return true;
    final wanted = state.selected;
    // Measured before the request, so the app never believes in a hold for
    // longer than the server does.
    final heldUntil = _now().add(BookingRules.seatLockTtl);
    safeEmit(state.c(loading: true));
    try {
      await r.lock(trip, from, to, wanted.toList());
      final seats = await r.status(trip, from, to);
      safeEmit(state.c(loading: false, seats: seats, selected: wanted, heldUntil: heldUntil));
      return true;
    } catch (e) {
      await _showWhatChanged(trip, from, to, wanted, AppFailure.from(e));
      return false;
    }
  }

  /// Someone was faster: show the current map and keep the seats still free.
  Future<void> _showWhatChanged(
    String trip,
    String from,
    String to,
    Set<String> wanted,
    AppFailure failure,
  ) async {
    var seats = state.seats;
    try {
      seats = await r.status(trip, from, to);
    } catch (_) {
      // The first failure is the one worth reporting.
    }
    final stillFree = {
      for (final s in seats)
        if (s.selectable && wanted.contains(s.id)) s.id,
    };
    safeEmit(state.c(loading: false, seats: seats, selected: stillFree, lockFailure: failure));
  }
}
