import 'wallet.dart';

abstract interface class WalletRepository {
  Future<Wallet?> wallet();
  Future<List<WalletTx>> txs(String walletId);
}
