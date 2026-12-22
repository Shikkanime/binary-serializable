import 'dart:convert';
import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:test/test.dart';

import 'fixtures/models.dart';
import 'fixtures/models.proto.dart';

const _animesPageProtobuf =
    'ClMKJDAwMDAwMDAzLTExMTEtMTExMS0xMTExLTExMTExMTExMTExMRIUTCdBdHRhcXVlIGRlcyBUaXRhbnMaD0F0dGFjayBvbiBUaXRhbiABIAAoAhABGAEgAygD';

void main() {
  group('legacy @ProtoMessage builder', () {
    test(
      'generates schema with declaration order, @ProtoOrder, and @ProtoNumber',
      () {
        expect(sampleAnimeSummaryProtoSchema.fields.keys.toList(), [
          1,
          2,
          3,
          4,
          5,
        ]);
        expect(sampleLocalizationProtoSchema.fields[1]!.enumValues, [
          'EN_US',
          'FR_FR',
          'JA_JP',
        ]);
        expect(sampleReorderedProtoSchema.fields[1]!.name, 'id');
        expect(sampleReorderedProtoSchema.fields[2]!.name, 'count');
        expect(sampleReorderedProtoSchema.fields[3]!.name, 'flag');
      },
    );

    test('decodes Kotlin Protobuf anime page via decodeProtobuf', () {
      final page = SamplePagedResult.fromJson(
        decodeProtobuf(
          Uint8List.fromList(base64Decode(_animesPageProtobuf)),
          pageSchema(sampleAnimeSummaryProtoSchema),
        ),
        SampleAnimeSummary.fromJson,
      );

      expect(page.data.single.title, "L'Attaque des Titans");
      expect(page.totalElements, 3);
    });
  });
}
