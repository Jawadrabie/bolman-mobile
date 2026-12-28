import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../../tickets/domain/boarding_pass_service.dart';
import '../domain/booking.dart';
import '../domain/booking_cache.dart';
import '../domain/booking_repository.dart';

enum BookingAction { cancelled, paid }

class BookingDetailsState extends Equatable {
  final bool loading, actionLoading;
  final BookingDetails? details;
  final AppFailure? error;

  /// The action that just succeeded. Set for one state only.
  final BookingAction? done;

  /// Set when [details] come from this device because there was no connection.
  final DateTime? savedAt;

  const BookingDetailsState({
    this.loading = false,
    this.actionLoading = false,
    this.details,
    this.error,
    this.done,
    this.savedAt,
  });

  @override
  List<Object?> get props => [loading, actionLoading, details, error, done, savedAt];
}

class BookingDetailsCubit extends SafeCubit<BookingDetailsState> {
  final BookingRepository r;
  final BookingCache cache;
  final BoardingPassService boardingPass;
  BookingDetailsCubit(this.r, this.cache, this.boardingPass) : super(const BookingDetailsState());

  Future<void> load(String id) async {
    safeEmit(BookingDetailsState(loading: state.details == null, details: state.details));
    try {
      safeEmit(BookingDetailsState(details: await _fetch(id)));
    } catch (e) {
      final failure = AppFailure.from(e);
      final saved = failure == AppFailure.network ? await cache.readDetails(id) : null;
      if (saved == null) {
        safeEmit(BookingDetailsState(details: state.details, error: failure));
      } else {
        safeEmit(BookingDetailsState(details: saved.value, savedAt: saved.savedAt));
      }
    }
  }

  /// Every fetch also updates what this phone can show without a connection.
  Future<BookingDetails> _fetch(String id) async {
    final details = await r.details(id);
    await cache.saveDetails(details);
    await boardingPass.sync(details);
    return details;
  }

  Future<bool> cancel(String id) => _act(id, () => r.cancel(id), BookingAction.cancelled);

  Future<bool> payPending(String id) => _act(id, () => r.payPending(id), BookingAction.paid);

  Future<bool> rate(String id, int stars) => _act(id, () => r.rate(id, stars), null);

  Future<bool> _act(String id, Future<void> Function() action, BookingAction? done) async {
    if (state.actionLoading) return false;
    final before = state.details;
    safeEmit(BookingDetailsState(actionLoading: true, details: before));
    try {
      await action();
    } catch (e) {
      safeEmit(BookingDetailsState(details: before, error: AppFailure.from(e)));
      return false;
    }
    // From here on the action has happened, whatever the refresh does.
    try {
      safeEmit(BookingDetailsState(details: await _fetch(id), done: done));
    } catch (_) {
      safeEmit(BookingDetailsState(details: before, done: done));
      if (done == BookingAction.cancelled) await boardingPass.remove(id);
    }
    return true;
  }
}
