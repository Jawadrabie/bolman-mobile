import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app_failure.dart';
import '../domain/trip.dart';
import '../domain/trip_repository.dart';

class DetailsState extends Equatable {
  final bool loading;
  final List<TripStop> stops;
  final AppFailure? error;
  const DetailsState({this.loading = false, this.stops = const [], this.error});
  @override
  List<Object?> get props => [loading, stops, error];
}

class DetailsCubit extends Cubit<DetailsState> {
  final TripRepository r;
  DetailsCubit(this.r) : super(const DetailsState());
  Future<void> load(String id) async {
    emit(const DetailsState(loading: true));
    try {
      emit(DetailsState(stops: await r.stops(id)));
    } catch (e) {
      emit(DetailsState(error: AppFailure.from(e)));
    }
  }
}
