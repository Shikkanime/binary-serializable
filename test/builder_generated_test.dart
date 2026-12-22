import 'package:binary_serializable/binary_serializable.dart';
import 'package:test/test.dart';

import 'fixtures/sample_models.proto.dart';

void main() {
  group('generated ProtoSchema fixtures', () {
    test('numbers fields by declaration order and excludes unknown enum', () {
      final fields = sampleAnimeSummaryProtoSchema.fields;

      expect(fields.keys.toList(), [1, 2, 3, 4, 5]);
      expect(fields[1]!.name, 'id');
      expect(fields[4]!.repeated, isTrue);
      expect(fields[4]!.enumValues, [
        'ANIMATION_DIGITAL_NETWORK',
        'CRUNCHYROLL',
        'DISNEY_PLUS',
        'NETFLIX',
        'PRIME_VIDEO',
      ]);
      expect(fields[5]!.kind, ProtoKind.integer);
    });

    test('respects @ProtoOrder ranks independently of Dart enum order', () {
      final localeField = sampleLocalizationProtoSchema.fields[1]!;

      expect(localeField.kind, ProtoKind.enumeration);
      expect(localeField.enumValues, ['EN_US', 'FR_FR', 'JA_JP']);
    });

    test('respects explicit @ProtoNumber annotations', () {
      final fields = sampleReorderedProtoSchema.fields;

      expect(fields.keys.toList(), [1, 2, 3]);
      expect(fields[1]!.name, 'id');
      expect(fields[2]!.name, 'count');
      expect(fields[3]!.name, 'flag');
      expect(fields[3]!.kind, ProtoKind.boolean);
    });

    test('links nested @ProtoMessage schemas and marks nullables', () {
      final detail = sampleAnimeDetailProtoSchema.fields;

      expect(detail[5]!.message, same(sampleLocalizationProtoSchema));
      expect(detail[5]!.repeated, isTrue);
      expect(detail[6]!.message, same(sampleAnimePlatformProtoSchema));
      expect(detail[7]!.message, same(sampleImageProtoSchema));
      expect(detail[8]!.nullable, isTrue);
      expect(detail[9]!.nullable, isTrue);
      expect(detail[9]!.kind, ProtoKind.enumeration);
    });
  });
}
