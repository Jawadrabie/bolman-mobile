import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app_failure.dart';
import '../../booking/domain/booking.dart';
import '../../booking/presentation/bookings_cubit.dart';
import '../../search/domain/trip.dart';
import '../domain/driver_repository.dart';
import '../domain/driver_trip_utils.dart';

class DriverTripsCubit extends Cubit<BookingsState> {
  final DriverRepository r;
  DriverTripsCubit(this.r) : super(const BookingsState());
  Trip? get activeTrip => pickDriverCurrentTrip(state.items.map((b) => b.trip).whereType<Trip>());
  Future<void> loadTrips() async {
    emit(const BookingsState(loading: true));
    try {
      final trips = await r.trips();
      emit(BookingsState(
          items: trips
              .map((e) => BookingSummary(
                  id: e.id,
                  status: e.status,
                  paymentStatus: '',
                  ticketMode: '',
                  count: 0,
                  total: e.finalPrice,
                  trip: e,
                  createdAt: e.departure))
              .toList()));
    } catch (e) {
      emit(BookingsState(error: AppFailure.from(e)));
    }
  }
}
