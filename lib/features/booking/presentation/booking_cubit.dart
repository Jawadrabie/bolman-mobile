import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../domain/booking_draft.dart';
import '../domain/booking_repository.dart';

class BookingState extends Equatable {
  final bool loading;
  final String? bookingId;
  final AppFailure? error;
  const BookingState({this.loading = false, this.bookingId, this.error});

  @override
  List<Object?> get props => [loading, bookingId, error];
}

class BookingCubit extends SafeCubit<BookingState> {
  final BookingRepository r;
  BookingCubit(this.r) : super(const BookingState());

  Future<void> confirm(BookingDraft d) async {
    // A second tap can arrive before the button is rebuilt as disabled.
    if (state.loading || state.bookingId != null) return;
    safeEmit(const BookingState(loading: true));
    try {
      final id = await r.confirmWallet(
        trip: d.trip,
        from: d.from,
        to: d.to,
        seats: [for (final s in d.seats) s.id],
        passengers: d.passengers,
        ticketMode: d.mode,
      );
      safeEmit(BookingState(bookingId: id));
    } catch (e) {
      final failure = AppFailure.from(e);
      // The connection may have dropped after the server took the payment, so
      // "failed" would be a guess. Send the user to their bookings instead.
      safeEmit(BookingState(error: failure == AppFailure.network ? AppFailure.paymentUnconfirmed : failure));
    }
  }
}
