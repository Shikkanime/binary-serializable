/// Fast zero-regex parser for ISO-8601 string [raw] produced by Kotlin
/// (`YYYY-MM-DDTHH:mm[:ss[.fraction]][Z|±HH:mm|±HHmm]`).
///
/// Falls back to [DateTime.parse] for any non-standard input so semantics always
/// match the Dart core library.
DateTime parseFastDateTime(String raw) {
  final len = raw.length;
  if (len < 16 || !_hasIsoSeparators(raw)) {
    return DateTime.parse(raw);
  }

  final year = _parse4(raw, 0);
  final month = _parse2(raw, 5);
  final day = _parse2(raw, 8);
  final hour = _parse2(raw, 11);
  final minute = _parse2(raw, 14);
  if (!_isValidDateParts(year, month, day) ||
      !_isValidTimeParts(hour, minute)) {
    return DateTime.parse(raw);
  }

  final tail = _parseSecondsAndFraction(raw, 16, len);
  if (tail == null) return DateTime.parse(raw);
  final (pos, second, millisecond, microsecond) = tail;

  if (pos == len) {
    return DateTime(
      year,
      month,
      day,
      hour,
      minute,
      second,
      millisecond,
      microsecond,
    );
  }

  final offsetMinutes = _parseTimezoneOffsetMinutes(raw, pos, len);
  if (offsetMinutes == null) return DateTime.parse(raw);

  final utc = DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
    second,
    millisecond,
    microsecond,
  );
  if (offsetMinutes == 0) return utc;
  return utc.subtract(Duration(minutes: offsetMinutes));
}

/// Formats [value] as an ISO-8601 string.
String formatFastDateTime(DateTime value) => value.toIso8601String();

/// Returns whether [raw] contains valid ISO-8601 date/time separators.
bool _hasIsoSeparators(String raw) {
  if (raw.codeUnitAt(4) != 0x2d ||
      raw.codeUnitAt(7) != 0x2d ||
      raw.codeUnitAt(13) != 0x3a) {
    return false;
  }
  final sep = raw.codeUnitAt(10);
  return sep == 0x54 || sep == 0x74 || sep == 0x20;
}

/// Returns whether [year], [month], and [day] are in basic calendar bounds.
bool _isValidDateParts(int year, int month, int day) {
  if (year < 0 || month < 1 || month > 12) return false;
  return day >= 1 && day <= 31;
}

/// Returns whether [hour] and [minute] are valid 24-hour clock values.
bool _isValidTimeParts(int hour, int minute) =>
    hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59;

/// Parses optional seconds and fractional digits from [raw] between [start]
/// and [len].
(int pos, int second, int millisecond, int microsecond)?
_parseSecondsAndFraction(String raw, int start, int len) {
  if (start >= len || raw.codeUnitAt(start) != 0x3a) {
    return (start, 0, 0, 0);
  }
  if (start + 3 > len) return null;
  final second = _parse2(raw, start + 1);
  if (second < 0 || second > 60) return null;

  final afterSec = start + 3;
  if (afterSec >= len || raw.codeUnitAt(afterSec) != 0x2e) {
    return (afterSec, second, 0, 0);
  }
  final frac = _parseFraction(raw, afterSec + 1, len);
  if (frac == null) return null;
  return (frac.$1, second, frac.$2, frac.$3);
}

/// Parses fractional second digits from [raw] between [start] and [len].
(int pos, int millisecond, int microsecond)? _parseFraction(
  String raw,
  int start,
  int len,
) {
  var pos = start;
  var fracValue = 0;
  var digits = 0;
  while (pos < len) {
    final d = raw.codeUnitAt(pos) - 0x30;
    if (d < 0 || d > 9) break;
    if (digits < 6) {
      fracValue = fracValue * 10 + d;
      digits++;
    }
    pos++;
  }
  if (pos == start) return null;
  while (digits < 6) {
    fracValue *= 10;
    digits++;
  }
  return (pos, fracValue ~/ 1000, fracValue % 1000);
}

/// Parses a timezone suffix (`Z` or `±HH[:mm]`) from [raw] at [pos]..[len].
int? _parseTimezoneOffsetMinutes(String raw, int pos, int len) {
  final tz = raw.codeUnitAt(pos);
  if (pos + 1 == len && (tz == 0x5a || tz == 0x7a)) return 0;
  if (tz != 0x2b && tz != 0x2d) return null;

  final sign = tz == 0x2d ? -1 : 1;
  final hm = _parseOffsetHourMinute(raw, pos + 1, len - (pos + 1));
  if (hm == null || !_isValidTimeParts(hm.$1, hm.$2)) return null;
  return sign * (hm.$1 * 60 + hm.$2);
}

/// Parses timezone offset hours/minutes from [raw] at [start] with [remaining]
/// characters left.
(int hours, int minutes)? _parseOffsetHourMinute(
  String raw,
  int start,
  int remaining,
) {
  if (remaining == 5 && raw.codeUnitAt(start + 2) == 0x3a) {
    return (_parse2(raw, start), _parse2(raw, start + 3));
  }
  if (remaining == 4) {
    return (_parse2(raw, start), _parse2(raw, start + 2));
  }
  if (remaining == 2) {
    return (_parse2(raw, start), 0);
  }
  return null;
}

/// Returns whether zero-based digit [code] is between `0` and `9`.
bool _isDigit(int code) => code >= 0 && code <= 9;

/// Parses two ASCII digits from [s] starting at [offset], or `-1` if invalid.
int _parse2(String s, int offset) {
  final a = s.codeUnitAt(offset) - 0x30;
  final b = s.codeUnitAt(offset + 1) - 0x30;
  if (!_isDigit(a) || !_isDigit(b)) return -1;
  return a * 10 + b;
}

/// Parses four ASCII digits from [s] starting at [offset], or `-1` if invalid.
int _parse4(String s, int offset) {
  final a = _parse2(s, offset);
  final b = _parse2(s, offset + 2);
  if (a < 0 || b < 0) return -1;
  return a * 100 + b;
}
