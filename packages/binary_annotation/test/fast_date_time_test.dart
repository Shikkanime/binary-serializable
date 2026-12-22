import 'package:binary_annotation/binary_annotation.dart';
import 'package:test/test.dart';

void main() {
  group('parseFastDateTime', () {
    const samples = [
      '2025-01-01T10:00',
      '2025-01-01T10:00:00',
      '2025-06-01T12:34:56',
      '2025-06-01T12:34:56.7',
      '2025-06-01T12:34:56.78',
      '2025-06-01T12:34:56.789',
      '2025-06-01T12:34:56.123456',
      '2025-06-01T12:34:56.123456789Z',
      '2025-06-01T12:34:56Z',
      '2025-06-01T12:34:56.123+02:00',
      '2025-06-01T12:34:56.123-05:30',
      '2025-06-01T12:34:56+0000',
      '2025-06-01 12:34:56.000',
      '2025-06-01', // fallback to DateTime.parse
    ];

    for (final raw in samples) {
      test('matches DateTime.parse for "$raw"', () {
        final actual = parseFastDateTime(raw);
        final expected = DateTime.parse(raw);

        expect(actual.isUtc, expected.isUtc);
        expect(actual.microsecondsSinceEpoch, expected.microsecondsSinceEpoch);
      });
    }
  });
}
