import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../domain/booking.dart';
import '../domain/booking_cache.dart';
import '../domain/booking_repository.dart';

class BookingsState extends Equatable {
  final bool loading;
  final List<BookingSummary> items;
  final AppFailure? error;

  /// Set when [items] come from this device because there was no connection.
  final DateTime? savedAt;

  const BookingsState({this.loading = false, this.items = const [], this.error, this.savedAt});

  @override
  List<Object?> get props => [loading, items, error, savedAt];
}

class BookingsCubit extends SafeCubit<BookingsState> {
  final BookingRepository r;
  final BookingCache cache;
  BookingsCubit(this.r, this.cache) : super(const BookingsState());

  Future<void> load() async {
    final before = state;
    safeEmit(BookingsState(loading: before.items.isEmpty, items: before.items, savedAt: before.savedAt));
    try {
      final items = await r.mine();
      safeEmit(BookingsState(items: items));
      await cache.saveAll(items);
    } catch (e) {
      final failure = AppFailure.from(e);
      final saved = failure == AppFailure.network ? await cache.readAll() : null;
      if (saved == null) {
        safeEmit(BookingsState(items: before.items, error: failure));
      } else {
        safeEmit(BookingsState(items: saved.value, savedAt: saved.savedAt));
      }
    }
  }

  Future<void> rate(String id, int stars) async {
    try {
      await r.rate(id, stars);
    } catch (e) {
      safeEmit(BookingsState(items: state.items, savedAt: state.savedAt, error: AppFailure.from(e)));
      return;
    }
    await load();
  }
}
