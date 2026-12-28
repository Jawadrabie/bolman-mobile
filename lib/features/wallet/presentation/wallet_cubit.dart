import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../domain/wallet.dart';
import '../domain/wallet_repository.dart';

class WalletState extends Equatable {
  final bool loading;
  final Wallet? wallet;
  final List<WalletTx> txs;
  final AppFailure? error;
  const WalletState({this.loading = false, this.wallet, this.txs = const [], this.error});
  @override
  List<Object?> get props => [loading, wallet, txs, error];
}

class WalletCubit extends SafeCubit<WalletState> {
  final WalletRepository r;
  WalletCubit(this.r) : super(const WalletState());
  Future<void> load() async {
    if (isClosed) return;
    safeEmit(const WalletState(loading: true));
    try {
      final w = await r.wallet();
      final txs = w == null ? const <WalletTx>[] : await r.txs(w.id);
      safeEmit(WalletState(wallet: w, txs: txs));
    } catch (e) {
      safeEmit(WalletState(error: AppFailure.from(e)));
    }
  }
}
