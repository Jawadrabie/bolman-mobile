class SeatStatus {
  final String id, status, column;
  final int number;
  final bool isOwnLock;
  SeatStatus(
      {required this.id,
      required this.status,
      required this.column,
      required this.number,
      this.isOwnLock = false});
  bool get available => status == 'available';
  bool get selectable => available || isOwnLock;
  factory SeatStatus.fromMap(Map<String, dynamic> m) => SeatStatus(
      id: m['bus_seat_id'],
      number: (m['seat_number'] as num).toInt(),
      column: m['column_position'] ?? '',
      status: m['status'],
      isOwnLock: m['is_own_lock'] == true);
}
