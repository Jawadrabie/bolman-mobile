import '../../domain/seat_status.dart';

/// Builds rows from API seats using [SeatStatus.column] (A,B,C,D) and [SeatStatus.number].
class BusSeatLayout {
  final List<String> columns;
  final List<List<SeatStatus?>> rows;
  final int aisleAfterIndex;

  const BusSeatLayout({
    required this.columns,
    required this.rows,
    required this.aisleAfterIndex,
  });

  factory BusSeatLayout.fromSeats(List<SeatStatus> seats) {
    if (seats.isEmpty) {
      return const BusSeatLayout(columns: [], rows: [], aisleAfterIndex: 0);
    }

    final cols = seats.map((s) => s.column.trim().toUpperCase()).where((c) => c.isNotEmpty).toSet().toList()
      ..sort();

    if (cols.isEmpty) {
      return _legacyLayout(seats);
    }

    final colCount = cols.length;
    final maxNum = seats.map((s) => s.number).reduce((a, b) => a > b ? a : b);
    final rowCount = (maxNum + colCount - 1) ~/ colCount;
    final byNumber = {for (final s in seats) s.number: s};

    final rows = <List<SeatStatus?>>[];
    for (var r = 0; r < rowCount; r++) {
      final row = <SeatStatus?>[];
      for (var c = 0; c < colCount; c++) {
        row.add(byNumber[r * colCount + c + 1]);
      }
      rows.add(row);
    }

    final aisleAfter = colCount >= 4
        ? 2
        : colCount == 3
            ? 2
            : colCount == 2
                ? 1
                : 0;

    return BusSeatLayout(columns: cols, rows: rows, aisleAfterIndex: aisleAfter);
  }

  static BusSeatLayout _legacyLayout(List<SeatStatus> seats) {
    const colCount = 4;
    final sorted = [...seats]..sort((a, b) => a.number.compareTo(b.number));
    final rows = <List<SeatStatus?>>[];
    for (var i = 0; i < sorted.length; i += colCount) {
      final row = <SeatStatus?>[];
      for (var c = 0; c < colCount; c++) {
        row.add(i + c < sorted.length ? sorted[i + c] : null);
      }
      rows.add(row);
    }
    return BusSeatLayout(columns: const ['A', 'B', 'C', 'D'], rows: rows, aisleAfterIndex: 2);
  }
}
