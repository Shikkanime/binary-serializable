import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:test/test.dart';

void main() {
  group('ProtobufWriter / ProtobufReader', () {
    test(
      'round-trips scalars, negative ints, ZigZag, fixed64, double, and bytes',
      () {
        final writer = ProtobufWriter()
          ..writeInt(1, 0)
          ..writeInt(2, 42)
          ..writeInt(3, 1000000)
          ..writeInt(4, -1)
          ..writeInt(5, -123456789)
          ..writeSignedInt(6, -987654)
          ..writeSignedInt(7, 987654)
          ..writeFixedInt(8, 1234567890123)
          ..writeFixedInt(9, -1234567890123)
          ..writeDouble(10, 3.141592653589793)
          ..writeBool(11, true)
          ..writeBool(12, false)
          ..writeString(13, 'Héllo 世界 🚀')
          ..writeBytes(14, Uint8List.fromList([0, 1, 2, 127, 255]))
          ..writeDateTime(15, DateTime.utc(2025, 6, 1, 12, 34, 56, 789))
          ..writeNested(16, (nested) {
            nested.writeString(1, 'inner');
            nested.writeInt(2, 7);
          });

        final reader = ProtobufReader(writer.toBytes());
        final seen = <int, Object?>{};

        while (!reader.isAtEnd) {
          final key = reader.readVarint();
          final number = key >> 3;
          switch (number) {
            case 1 || 2 || 3 || 4 || 5:
              seen[number] = reader.readVarint();
            case 6 || 7:
              seen[number] = reader.readZigZagInt();
            case 8 || 9:
              seen[number] = reader.readFixed64();
            case 10:
              seen[number] = reader.readDouble();
            case 11 || 12:
              seen[number] = reader.readBool();
            case 13:
              seen[number] = reader.readString();
            case 14:
              seen[number] = reader.readBytes();
            case 15:
              seen[number] = reader.readDateTime();
            case 16:
              final end = reader.pushLimit();
              String? s;
              int? n;
              while (reader.offset < end) {
                final mk = reader.readVarint();
                switch (mk >> 3) {
                  case 1:
                    s = reader.readString();
                  case 2:
                    n = reader.readVarint();
                  default:
                    reader.skip(mk & 7);
                }
              }
              seen[number] = (s, n);
            default:
              reader.skip(key & 7);
          }
        }

        expect(seen[1], 0);
        expect(seen[2], 42);
        expect(seen[3], 1000000);
        expect(seen[4], -1);
        expect(seen[5], -123456789);
        expect(seen[6], -987654);
        expect(seen[7], 987654);
        expect(seen[8], 1234567890123);
        expect(seen[9], -1234567890123);
        expect(seen[10], 3.141592653589793);
        expect(seen[11], isTrue);
        expect(seen[12], isFalse);
        expect(seen[13], 'Héllo 世界 🚀');
        expect(seen[14], Uint8List.fromList([0, 1, 2, 127, 255]));
        expect(seen[15], DateTime.utc(2025, 6, 1, 12, 34, 56, 789));
        expect(seen[16], ('inner', 7));
      },
    );

    test('reads float32 wire type 5', () {
      final data = ByteData(4)..setFloat32(0, 1.5, Endian.little);
      final reader = ProtobufReader(data.buffer.asUint8List());
      expect(reader.readFloat(), 1.5);
    });

    test('skip enforces bounds on fixed-width wire types', () {
      expect(() => ProtobufReader(Uint8List(4)).skip(1), throwsFormatException);
      expect(() => ProtobufReader(Uint8List(2)).skip(5), throwsFormatException);
      expect(
        () => ProtobufReader(Uint8List.fromList([0x0a, 0x05])).skip(2),
        throwsFormatException,
      );
      expect(
        () => ProtobufReader(Uint8List.fromList([0x80])).readVarint(),
        throwsFormatException,
      );
    });
  });
}
