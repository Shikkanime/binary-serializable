import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:test/test.dart';

void main() {
  group('legacy decodeProtobuf fixes', () {
    test('defaults nullable int?, bool?, double?, bytes? to null', () {
      const schema = ProtoSchema({
        1: ProtoField('id', ProtoKind.string),
        2: ProtoField('optInt', ProtoKind.integer, nullable: true),
        3: ProtoField('optBool', ProtoKind.boolean, nullable: true),
        4: ProtoField('optDouble', ProtoKind.floating, nullable: true),
        5: ProtoField('optBytes', ProtoKind.bytes, nullable: true),
        6: ProtoField('reqInt', ProtoKind.integer),
        7: ProtoField('reqBool', ProtoKind.boolean),
      });

      final decoded = decodeProtobuf(Uint8List(0), schema);

      expect(decoded['id'], '');
      expect(decoded['optInt'], isNull);
      expect(decoded['optBool'], isNull);
      expect(decoded['optDouble'], isNull);
      expect(decoded['optBytes'], isNull);
      expect(decoded['reqInt'], 0);
      expect(decoded['reqBool'], isFalse);
    });

    test('decodes floating and bytes fields and pageSchema', () {
      const itemSchema = ProtoSchema({
        1: ProtoField('score', ProtoKind.floating),
        2: ProtoField('raw', ProtoKind.bytes),
      });
      final writer = ProtobufWriter()
        ..writeNested(1, (nested) {
          nested.writeDouble(1, 9.5);
          nested.writeBytes(2, Uint8List.fromList([1, 2, 3]));
        })
        ..writeInt(2, 1)
        ..writeInt(3, 20)
        ..writeInt(4, 2)
        ..writeInt(5, 40);

      final decoded = decodeProtobuf(writer.toBytes(), pageSchema(itemSchema));

      final row =
          (decoded['data'] as List<dynamic>).single as Map<String, dynamic>;
      expect(row['score'], 9.5);
      expect(row['raw'], Uint8List.fromList([1, 2, 3]));
      expect(decoded['totalElements'], 40);
    });
  });
}
