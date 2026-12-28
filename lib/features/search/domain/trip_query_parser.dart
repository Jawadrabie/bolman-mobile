import '../../../data/models.dart';
import 'trip_query.dart';

/// Turns "رحلة من حلب إلى دمشق غداً صباحاً" or "Aleppo to Damascus tomorrow
/// morning" into search filters. Rule based, so it is offline and predictable.
abstract final class TripQueryParser {
  static const maxInputLength = 200;

  static TripQuery parse(String input, {required List<City> cities, required DateTime today}) {
    final limited = input.length > maxInputLength ? input.substring(0, maxInputLength) : input;
    final text = normalize(limited);
    if (text.isEmpty) return const TripQuery();
    final route = _route(text, cities);
    return TripQuery(
      fromCityId: route.from,
      toCityId: route.to,
      date: _date(text, DateTime(today.year, today.month, today.day)),
      dayPart: _dayPart(text),
    );
  }

  /// Folds the spelling differences people type without thinking about them:
  /// hamza forms, taa marbuta, diacritics, Arabic digits, case, punctuation.
  static String normalize(String input) {
    final folded = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        folded.writeCharCode(rune - 0x0660 + 0x30);
      } else {
        folded.writeCharCode(rune);
      }
    }
    return folded
        .toString()
        .replaceAll(RegExp('[\u064B-\u0652\u0640\u0621]'), '')
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        // Separators survive only between digits, where they are part of a date.
        .replaceAllMapped(RegExp(r'(\d)[/.\-](?=\d)'), (m) => '${m[1]}/')
        .replaceAll(RegExp(r'(?<!\d)/|/(?!\d)'), ' ')
        .replaceAll(RegExp('[^a-z0-9/\u0600-\u06FF]+'), ' ')
        .replaceAll(RegExp('[،؟؛]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _has(String text, String pattern) => RegExp('(?:^| )(?:$pattern)(?= |\$)').hasMatch(text);

  // Route

  /// Every spelling of one city. The backend stores one of them as the name.
  static const _cityNames = [
    ['دمشق', 'الشام', 'damascus', 'dimashq', 'sham'],
    ['حلب', 'aleppo', 'halab', 'alepo'],
    ['حمص', 'homs', 'hims'],
    ['حماة', 'حما', 'hama', 'hamah'],
    ['اللاذقية', 'لاذقية', 'اللادقية', 'latakia', 'lattakia', 'ladhiqiyah'],
    ['طرطوس', 'tartus', 'tartous'],
    ['دير الزور', 'ديرالزور', 'الدير', 'deir ez-zor', 'deir ezzor', 'deir al-zor', 'der ezzor'],
    ['درعا', 'daraa', 'deraa', 'dara'],
    ['إدلب', 'idlib', 'idleb'],
    ['الرقة', 'raqqa', 'raqa'],
    ['الحسكة', 'hasakah', 'al-hasakah', 'hasaka'],
    ['السويداء', 'sweida', 'suwayda', 'as-suwayda'],
    ['القامشلي', 'qamishli', 'kamishli'],
    ['القنيطرة', 'quneitra'],
  ];

  static ({String? from, String? to}) _route(String text, List<City> cities) {
    final mentions = <_Mention>[];
    for (final city in cities) {
      final name = normalize(city.name);
      final known = _cityNames.where((names) => names.any((n) => normalize(n) == name)).firstOrNull;
      for (final alias in {name, ...?known?.map(normalize)}) {
        if (alias.isNotEmpty) mentions.addAll(_mentionsOf(text, alias, city.id));
      }
    }
    // Where two spellings overlap ("الدير" inside "دير الزور"), keep the longest.
    mentions.sort((a, b) => a.start != b.start ? a.start - b.start : b.end - a.end);
    final kept = <_Mention>[];
    for (final m in mentions) {
      if (kept.isEmpty || m.start >= kept.last.end) kept.add(m);
    }

    String? from = kept.where((m) => m.role == _Role.from).firstOrNull?.cityId;
    String? to = kept.where((m) => m.role == _Role.to).firstOrNull?.cityId;
    final unmarked = [
      for (final m in kept)
        if (m.role == null && m.cityId != from && m.cityId != to) m.cityId,
    ];
    // "حلب دمشق" reads as origin then destination; a lone city is a destination.
    if (from == null && (to != null || unmarked.length > 1) && unmarked.isNotEmpty) {
      from = unmarked.removeAt(0);
    }
    if (to == null && unmarked.isNotEmpty) to = unmarked.first;
    return from == to ? (from: null, to: to) : (from: from, to: to);
  }

  static Iterable<_Mention> _mentionsOf(String text, String alias, String cityId) sync* {
    // "to" can be glued on: ل + دمشق = لدمشق, and ل + الشام = للشام.
    final glued = alias.startsWith('ال') ? 'لل${alias.substring(2)}' : 'ل$alias';
    final pattern = RegExp(
      '(?:^| )(?:(من|from|leaving|الي|to|towards|نحو|علي|ع) )?(?:(${RegExp.escape(glued)})|${RegExp.escape(alias)})(?= |\$)',
    );
    for (final m in pattern.allMatches(text)) {
      final marker = m[1];
      final role = marker == 'من' || marker == 'from' || marker == 'leaving'
          ? _Role.from
          : marker != null || m[2] != null
              ? _Role.to
              : null;
      yield _Mention(m.start, m.end, cityId, role);
    }
  }

  // Date

  static const _weekdays = [
    'monday|mon|الاثنين|الاتنين|اثنين',
    'tuesday|tue|الثلاثا|التلاتا|ثلاثا',
    'wednesday|wed|الاربعا|اربعا',
    'thursday|thu|الخميس|خميس',
    'friday|fri|الجمعه|جمعه',
    'saturday|sat|السبت|سبت',
    'sunday|sun|الاحد|احد',
  ];

  static const _months = [
    'january|jan|كانون الثاني|يناير',
    'february|feb|شباط|فبراير',
    'march|mar|اذار|مارس',
    'april|apr|نيسان|ابريل',
    'may|ايار|مايو',
    'june|jun|حزيران|يونيو',
    'july|jul|تموز|يوليو',
    'august|aug|اب|اغسطس',
    'september|sep|ايلول|سبتمبر',
    'october|oct|تشرين الاول|اكتوبر',
    'november|nov|تشرين الثاني|نوفمبر',
    'december|dec|كانون الاول|ديسمبر',
  ];

  static DateTime? _date(String text, DateTime today) {
    DateTime plus(int days) => DateTime(today.year, today.month, today.day + days);

    final iso = RegExp(r'(?:^| )(\d{4})/(\d{1,2})/(\d{1,2})(?= |$)').firstMatch(text);
    if (iso != null) return _valid(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
    final numeric = RegExp(r'(?:^| )(\d{1,2})/(\d{1,2})(?:/(\d{4}))?(?= |$)').firstMatch(text);
    if (numeric != null) {
      return _dayMonth(int.parse(numeric[1]!), int.parse(numeric[2]!), today,
          year: int.tryParse(numeric[3] ?? ''));
    }
    for (var i = 0; i < _months.length; i++) {
      final m = RegExp('(?:^| )(?:(\\d{1,2}) (?:${_months[i]})|(?:${_months[i]}) (\\d{1,2}))(?= |\$)')
          .firstMatch(text);
      if (m != null) return _dayMonth(int.parse(m[1] ?? m[2]!), i + 1, today);
    }

    if (_has(text, 'day after tomorrow|after tomorrow|بعد غد|بعد غدا|بعد بكرا|بعد بكره')) return plus(2);
    if (_has(text, 'tomorrow|غدا|غد|بكرا|بكره')) return plus(1);
    final inDays =
        RegExp(r'(?:^| )(?:in|after|بعد|خلال) (\d{1,2}) (?:days?|ايام|يوم)(?= |$)').firstMatch(text);
    if (inDays != null) return plus(int.parse(inDays[1]!));
    if (_has(text, 'بعد يومين')) return plus(2);
    if (_has(text, 'today|tonight|اليوم|الليله')) return today;

    for (var i = 0; i < _weekdays.length; i++) {
      if (!_has(text, _weekdays[i])) continue;
      final ahead = (i + 1 - today.weekday) % 7;
      // On a Friday, "Friday" is today but "next Friday" is a week away.
      return plus(ahead == 0 && _has(text, 'next|القادم|القادمه|الجاي|الجايه') ? 7 : ahead);
    }
    return null;
  }

  /// A day and month without a year means the next time that date comes round.
  static DateTime? _dayMonth(int day, int month, DateTime today, {int? year}) {
    if (year != null) return _valid(year, month, day);
    final thisYear = _valid(today.year, month, day);
    return thisYear != null && !thisYear.isBefore(today) ? thisYear : _valid(today.year + 1, month, day);
  }

  /// DateTime rolls 31/2 over into March; treat that as "not a date" instead.
  static DateTime? _valid(int year, int month, int day) {
    final date = DateTime(year, month, day);
    return date.month == month && date.day == day ? date : null;
  }

  static DayPart? _dayPart(String text) {
    if (_has(text, 'morning|صباحا|صباح|الصباح|الصبح|صبح|بكير')) return DayPart.morning;
    if (_has(text, 'afternoon|noon|ظهرا|ظهر|الظهر|عصرا|عصر|العصر')) return DayPart.afternoon;
    if (_has(text, 'evening|مسا|المسا|مسااا?')) return DayPart.evening;
    if (_has(text, 'night|tonight|ليلا|ليل|الليل|الليله|بالليل')) return DayPart.night;
    return null;
  }
}

enum _Role { from, to }

class _Mention {
  const _Mention(this.start, this.end, this.cityId, this.role);
  final int start, end;
  final String cityId;
  final _Role? role;
}
