import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:test/test.dart';

void main() {
  group('CborWriter / CborReader', () {
    test(
      'round-trips ints, floats, bools, null, strings, bytes, and containers',
      () {
        final writer = CborWriter()
          ..writeMapHeader(9)
          ..writeString('pos')
          ..writeInt(100000)
          ..writeString('neg')
          ..writeInt(-123456)
          ..writeString('flt')
          ..writeDouble(2.718281828)
          ..writeString('t')
          ..writeBool(true)
          ..writeString('n')
          ..writeNull()
          ..writeString('s')
          ..writeString('Épisode 1 🎬')
          ..writeString('b')
          ..writeBytes(Uint8List.fromList([10, 20, 30]))
          ..writeString('arr')
          ..writeArrayHeader(3)
          ..writeInt(1)
          ..writeInt(2)
          ..writeInt(3)
          ..writeString('dt')
          ..writeDateTime(DateTime.utc(2025, 1, 1, 10, 0, 0));

        final reader = CborReader(writer.toBytes());
        final result = <String, Object?>{};
        reader.readMap((key) {
          switch (key) {
            case 'pos' || 'neg':
              result[key] = reader.readInt();
            case 'flt':
              result[key] = reader.readDouble();
            case 't':
              result[key] = reader.readBool();
            case 'n':
              expect(reader.peekIsNull(), isTrue);
              reader.readNull();
              result[key] = null;
            case 's':
              result[key] = reader.readString();
            case 'b':
              result[key] = reader.readBytes();
            case 'arr':
              final items = <int>[];
              reader.readArray(() => items.add(reader.readInt()));
              result[key] = items;
            case 'dt':
              result[key] = reader.readDateTime();
            default:
              reader.skip();
          }
        });

        expect(result['pos'], 100000);
        expect(result['neg'], -123456);
        expect(result['flt'], 2.718281828);
        expect(result['t'], isTrue);
        expect(result['n'], isNull);
        expect(result['s'], 'Épisode 1 🎬');
        expect(result['b'], Uint8List.fromList([10, 20, 30]));
        expect(result['arr'], [1, 2, 3]);
        expect(result['dt'], DateTime.utc(2025, 1, 1, 10));
      },
    );

    test('reads indefinite-length maps, arrays, and strings', () {
      // {_ "k": [_ "a", "b"]} encoded with indefinite-length headers (0xbf, 0x9f, 0xff)
      final bytes = Uint8List.fromList([
        0xbf, // indefinite map
        0x61, 0x6b, // "k"
        0x9f, // indefinite array
        0x7f, 0x61, 0x61, 0x61, 0x62, 0xff, // indefinite string "ab"
        0x61, 0x63, // "c"
        0xff, // end array
        0x64, 0x73, 0x6b, 0x69, 0x70, // "skip"
        0x9f, 0x01, 0x02, 0xff, // skipped indefinite array
        0xff, // end map
      ]);

      final reader = CborReader(bytes);
      final out = <String>[];
      reader.readMap((key) {
        if (key == 'k') {
          reader.readArray(() => out.add(reader.readString()));
        } else {
          reader.skip();
        }
      });

      expect(out, ['ab', 'c']);
    });

    test('decodes float16, float32, and tagged DateTime', () {
      // 0xf9 0x3c 0x00 = float16(1.0)
      expect(
        CborReader(Uint8List.fromList([0xf9, 0x3c, 0x00])).readDouble(),
        1.0,
      );
      // 0xfa 0x3f 0xc0 0x00 0x00 = float32(1.5)
      expect(
        CborReader(Uint8List.fromList([0xfa, 0x3f, 0xc0, 0x00, 0x00]))
            .readDouble(),
        1.5,
      );
      // Tag 0 ("2025-01-01T00:00:00Z")
      final writer = CborWriter()..writeString('2025-01-01T00:00:00Z');
      final tagged = Uint8List.fromList([0xc0, ...writer.toBytes()]);
      expect(CborReader(tagged).readDateTime(), DateTime.utc(2025, 1, 1));
    });
  });
}
