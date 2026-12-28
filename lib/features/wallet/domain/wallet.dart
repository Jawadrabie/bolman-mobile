import '../../../core/datetime_utils.dart';

class Wallet {
  final String id;
  final double balance;
  Wallet({required this.id, required this.balance});
  factory Wallet.fromMap(Map<String, dynamic> m) =>
      Wallet(id: m['id'], balance: (m['balance'] as num).toDouble());
}

class WalletTx {
  final String id, type, source, status;
  final double amount;
  final String? notes;
  final double? balanceAfter;
  final DateTime createdAt;
  WalletTx(
      {required this.id,
      required this.type,
      required this.source,
      required this.status,
      required this.amount,
      this.notes,
      this.balanceAfter,
      required this.createdAt});
  factory WalletTx.fromMap(Map<String, dynamic> m) => WalletTx(
      id: m['id'],
      type: m['transaction_type'],
      source: m['source_type'],
      status: m['status'],
      amount: (m['amount'] as num).toDouble(),
      notes: m['notes'],
      balanceAfter: m['balance_after'] == null ? null : (m['balance_after'] as num).toDouble(),
      createdAt: parseApiDateTime(m['created_at']));
}
