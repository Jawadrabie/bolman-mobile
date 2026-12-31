import 'dart:math';

typedef Row = Map<String, dynamic>;

class DemoError implements Exception {
  final String message, code;
  final int status;
  const DemoError(this.message, {this.code = 'P0001', this.status = 400});

  @override
  String toString() => message;
}

/// Foreign keys the app embeds through: table -> column -> referenced table.
const _foreignKeys = <String, Map<String, String>>{
  'buses': {'company_id': 'companies'},
  'bus_seats': {'bus_id': 'buses'},
  'drivers': {'user_id': 'users', 'company_id': 'companies'},
  'trips': {
    'company_id': 'companies',
    'bus_id': 'buses',
    'driver_id': 'drivers',
    'origin_city_id': 'cities',
    'destination_city_id': 'cities',
  },
  'trip_stops': {'trip_id': 'trips', 'city_id': 'cities', 'rest_stop_id': 'rest_stops'},
  'bookings': {'trip_id': 'trips', 'booker_user_id': 'users'},
  'booking_passengers': {'booking_id': 'bookings'},
  'booking_seats': {'booking_id': 'bookings', 'bus_seat_id': 'bus_seats'},
  'tickets': {'booking_id': 'bookings', 'booking_passenger_id': 'booking_passengers'},
  'payments': {'booking_id': 'bookings'},
};

typedef _Test = bool Function(Row row);

class _Embed {
  final String alias, table;
  final String? hint;
  final bool inner;
  final _Select select;
  _Embed(this.alias, this.table, this.hint, this.inner, this.select);
}

class _Select {
  final columns = <String>[];
  final embeds = <_Embed>[];
}

/// In-memory tables plus the subset of PostgREST the repositories use: nested
/// embeds (aliases, foreign key hints, `!inner`), filters, ordering and limits.
class DemoDatabase {
  final Map<String, List<Row>> tables;
  final Random random;

  DemoDatabase(this.tables, this.random);

  List<Row> rows(String table) =>
      tables[table] ?? (throw DemoError('relation "$table" does not exist', code: '42P01', status: 404));

  Iterable<Row> where(String table, String column, Object? value) => rows(table).where((r) => r[column] == value);

  Row? find(String table, Object? id) => id == null ? null : where(table, 'id', id).firstOrNull;

  String hex(int length) => List.generate(length, (_) => random.nextInt(16).toRadixString(16)).join();

  String uuid() => '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';

  Row insert(String table, Row values) {
    final row = <String, dynamic>{
      'id': uuid(),
      'created_at': DateTime.now().toUtc().toIso8601String(),
      ...values,
    };
    rows(table).add(row);
    return row;
  }

  /// Runs a PostgREST query string such as `select=id,cities(name)&status=eq.active`.
  List<Row> select(String table, Map<String, String> params) {
    final select = _parseSelect(params['select'] ?? '*');
    final filters = _parseFilters(params);
    final result = <Row>[];
    for (final row in _sorted(rows(table), params['order'])) {
      final projected = _project(table, row, select, filters, '');
      if (projected != null) result.add(projected);
    }
    final limit = int.tryParse(params['limit'] ?? '');
    return limit == null ? result : result.take(limit).toList();
  }

  List<Row> update(String table, Map<String, String> params, Row patch) {
    final tests = _parseFilters(params)[''] ?? const <_Test>[];
    final changed = rows(table).where((r) => tests.every((t) => t(r))).toList();
    for (final row in changed) {
      row.addAll(patch);
    }
    final select = _parseSelect(params['select'] ?? '*');
    return changed.map((r) => _project(table, r, select, const {}, '')!).toList();
  }

  List<Row> _sorted(List<Row> source, String? order) {
    if (order == null) return source;
    final [column, ...modifiers] = order.split(',').first.split('.');
    final sign = modifiers.contains('desc') ? -1 : 1;
    return [...source]..sort((a, b) => sign * _compare(a[column], b[column]));
  }

  Row? _project(String table, Row row, _Select select, Map<String, List<_Test>> filters, String path) {
    if (!(filters[path] ?? const []).every((test) => test(row))) return null;
    final result = <String, dynamic>{};
    for (final column in select.columns) {
      if (column == '*') {
        result.addAll(row);
      } else {
        result[column] = row[column];
      }
    }
    for (final embed in select.embeds) {
      final next = path.isEmpty ? embed.alias : '$path.${embed.alias}';
      final parentColumn = _link(_foreignKeys[table], embed.table, embed.hint);
      if (parentColumn != null) {
        final target = find(embed.table, row[parentColumn]);
        final child = target == null ? null : _project(embed.table, target, embed.select, filters, next);
        if (embed.inner && child == null) return null;
        result[embed.alias] = child;
        continue;
      }
      final childColumn = _link(_foreignKeys[embed.table], table, embed.hint);
      if (childColumn == null) throw DemoError("No relationship between '$table' and '${embed.table}'");
      final children = where(embed.table, childColumn, row['id'])
          .map((child) => _project(embed.table, child, embed.select, filters, next))
          .whereType<Row>()
          .toList();
      if (embed.inner && children.isEmpty) return null;
      result[embed.alias] = children;
    }
    return result;
  }

  static String? _link(Map<String, String>? columns, String target, String? hint) => columns?.entries
      .where((e) => e.value == target && (hint == null || hint.contains(e.key)))
      .firstOrNull
      ?.key;

  static List<String> _split(String input) {
    final parts = <String>[];
    var depth = 0, start = 0;
    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      if (char == '(') depth++;
      if (char == ')') depth--;
      if (char == ',' && depth == 0) {
        parts.add(input.substring(start, i));
        start = i + 1;
      }
    }
    parts.add(input.substring(start));
    return parts.where((p) => p.isNotEmpty).toList();
  }

  static _Select _parseSelect(String input) {
    final node = _Select();
    for (final part in _split(input.replaceAll(RegExp(r'\s+'), ''))) {
      final open = part.indexOf('(');
      if (open == -1) {
        node.columns.add(part);
        continue;
      }
      final head = part.substring(0, open);
      final colon = head.indexOf(':');
      final [table, ...modifiers] = head.substring(colon + 1).split('!');
      node.embeds.add(_Embed(
        colon == -1 ? table : head.substring(0, colon),
        table,
        modifiers.where((m) => m != 'inner').firstOrNull,
        modifiers.contains('inner'),
        _parseSelect(part.substring(open + 1, part.length - 1)),
      ));
    }
    return node;
  }

  static Map<String, List<_Test>> _parseFilters(Map<String, String> params) {
    final result = <String, List<_Test>>{};
    params.forEach((key, value) {
      if (const {'select', 'order', 'limit', 'offset', 'columns'}.contains(key)) return;
      final dot = key.lastIndexOf('.');
      final path = dot == -1 ? '' : key.substring(0, dot);
      // Two bounds on one column arrive joined by the server as separate entries.
      for (final expression in value.split('\u0000')) {
        result.putIfAbsent(path, () => []).add(_parseTest(key.substring(dot + 1), expression));
      }
    });
    return result;
  }

  static _Test _parseTest(String column, String expression) {
    if (expression.startsWith('not.')) {
      final inner = _parseTest(column, expression.substring(4));
      return (row) => !inner(row);
    }
    final dot = expression.indexOf('.');
    final operand = expression.substring(dot + 1);
    return switch (expression.substring(0, dot)) {
      'eq' => (row) => '${row[column]}' == operand,
      'gte' => (row) => row[column] != null && _compare(row[column], operand) >= 0,
      'lte' => (row) => row[column] != null && _compare(row[column], operand) <= 0,
      'is' => (row) => '${row[column]}' == operand,
      'in' => () {
          final values = operand.substring(1, operand.length - 1).replaceAll('"', '').split(',').toSet();
          return (Row row) => values.contains('${row[column]}');
        }(),
      final operator => throw DemoError('Unsupported filter "$operator"'),
    };
  }

  static final _timestamp = RegExp(r'^\d{4}-\d{2}-\d{2}T');
  static final _zone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$');

  /// Timestamps compare as instants; without a zone they mean UTC, as on the server.
  static int _compare(Object? a, Object? b) {
    if (a is num && b is num) return a.compareTo(b);
    final x = '$a', y = '$b';
    if (_timestamp.hasMatch(x) && _timestamp.hasMatch(y)) return _instant(x).compareTo(_instant(y));
    return x.compareTo(y);
  }

  static DateTime _instant(String text) => DateTime.parse(_zone.hasMatch(text) ? text : '${text}Z');
}
