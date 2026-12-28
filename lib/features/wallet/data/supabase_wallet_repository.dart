import 'dart:async';

import '../../../core/config.dart';
import '../domain/wallet.dart';
import '../domain/wallet_repository.dart';

class SupabaseWalletRepository implements WalletRepository {
  @override
  Future<Wallet?> wallet() async {
    final u = sb.auth.currentUser;
    if (u == null) return null;
    final d = await sb.from('wallets').select('id,balance').eq('user_id', u.id).maybeSingle();
    return d == null ? null : Wallet.fromMap(Map<String, dynamic>.from(d));
  }

  @override
  Future<List<WalletTx>> txs(String walletId) async {
    final d = await sb
        .from('wallet_transactions')
        .select()
        .eq('wallet_id', walletId)
        .order('created_at', ascending: false)
        .limit(100);
    return (d as List).map((e) => WalletTx.fromMap(Map<String, dynamic>.from(e))).toList();
  }
}
