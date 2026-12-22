/// Fast zero-regex parser for standard ISO-8601 timestamps produced by Kotlin
/// (`YYYY-MM-DDTHH:mm[:ss[.fraction]][Z|±HH:mm|±HHmm]`).
///
/// Falls back to [DateTime.parse] for any non-standard input so semantics always
/// match the Dart core library.
DateTime parseFastDateTime(String raw) {
  final len = raw.length;
  if (len < 16) return DateTime.parse(raw);

  // Check YYYY-MM-DD(T|t| )HH:mm separators.
  final sep = raw.codeUnitAt(10);
  if (raw.codeUnitAt(4) != 0x2d ||
      raw.codeUnitAt(7) != 0x2d ||
      (sep != 0x54 && sep != 0x74 && sep != 0x20) ||
      raw.codeUnitAt(13) != 0x3a) {
    return DateTime.parse(raw);
  }

  final year = _parse4(raw, 0);
  final month = _parse2(raw, 5);
  final day = _parse2(raw, 8);
  final hour = _parse2(raw, 11);
  final minute = _parse2(raw, 14);
  if (year < 0 ||
      month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return DateTime.parse(raw);
  }

  var pos = 16;
  var second = 0;
  var millisecond = 0;
  var microsecond = 0;

  if (pos < len && raw.codeUnitAt(pos) == 0x3a) {
    if (pos + 3 > len) return DateTime.parse(raw);
    second = _parse2(raw, pos + 1);
    if (second < 0 || second > 60) return DateTime.parse(raw);
    pos += 3;

    if (pos < len && raw.codeUnitAt(pos) == 0x2e) {
      pos++;
      final fracStart = pos;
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
      if (pos == fracStart) return DateTime.parse(raw);
      while (digits < 6) {
        fracValue *= 10;
        digits++;
      }
      millisecond = fracValue ~/ 1000;
      microsecond = fracValue % 1000;
    }
  }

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

  final tz = raw.codeUnitAt(pos);
  if (pos + 1 == len && (tz == 0x5a || tz == 0x7a)) {
    return DateTime.utc(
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

  if (tz == 0x2b || tz == 0x2d) {
    final sign = tz == 0x2d ? -1 : 1;
    final remaining = len - (pos + 1);
    int offsetHours;
    int offsetMinutes;
    if (remaining == 5 && raw.codeUnitAt(pos + 3) == 0x3a) {
      offsetHours = _parse2(raw, pos + 1);
      offsetMinutes = _parse2(raw, pos + 4);
    } else if (remaining == 4) {
      offsetHours = _parse2(raw, pos + 1);
      offsetMinutes = _parse2(raw, pos + 3);
    } else if (remaining == 2) {
      offsetHours = _parse2(raw, pos + 1);
      offsetMinutes = 0;
    } else {
      return DateTime.parse(raw);
    }
    if (offsetHours < 0 ||
        offsetHours > 23 ||
        offsetMinutes < 0 ||
        offsetMinutes > 59) {
      return DateTime.parse(raw);
    }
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
    final totalMinutes = sign * (offsetHours * 60 + offsetMinutes);
    if (totalMinutes == 0) return utc;
    return utc.subtract(Duration(minutes: totalMinutes));
  }

  return DateTime.parse(raw);
}

/// Formats [value] as an ISO-8601 string.
String formatFastDateTime(DateTime value) => value.toIso8601String();

int _parse2(String s, int offset) {
  final a = s.codeUnitAt(offset) - 0x30;
  final b = s.codeUnitAt(offset + 1) - 0x30;
  if (a < 0 || a > 9 || b < 0 || b > 9) return -1;
  return a * 10 + b;
}

int _parse4(String s, int offset) {
  final a = _parse2(s, offset);
  final b = _parse2(s, offset + 2);
  if (a < 0 || b < 0) return -1;
  return a * 100 + b;
}
