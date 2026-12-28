import 'package:flutter_bloc/flutter_bloc.dart';

class SafeCubit<T> extends Cubit<T> {
  SafeCubit(super.initialState);

  void safeEmit(T state) {
    if (!isClosed) emit(state);
  }
}
