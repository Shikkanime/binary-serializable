import 'dart:convert';
import 'dart:typed_data';

import 'package:binary_serializable/binary_serializable.dart';
import 'package:test/test.dart';

import 'fixtures/sample_models.dart';
import 'fixtures/sample_models.proto.dart';

const _animesPageProtobuf =
    'ClMKJDAwMDAwMDAzLTExMTEtMTExMS0xMTExLTExMTExMTExMTExMRIUTCdBdHRhcXVlIGRlcyBUaXRhbnMaD0F0dGFjayBvbiBUaXRhbiABIAAoAhABGAEgAygD';
const _animeDetailProtobuf =
    'CiQwMDAwMDAwMS0xMTExLTExMTEtMTExMS0xMTExMTExMTExMTESCU9uZSBQaWVjZRoQMjAyNS0wMS0wMVQxMDowMCIQMjAyNS0wNi0wMVQxMjowMCozCAISHkxlIHBpcmF0ZSBhdSBjaGFwZWF1IGRlIHBhaWxsZRoPR29tdSBHb211IG5vIE1pKh4IARIJT25lIFBpZWNlGg9Hb211IEdvbXUgbm8gTWkyCAgBEgQxMDAwMggIABIEMTAwMTowCAESLGh0dHBzOi8vY2RuLmV4YW1wbGUuY29tL29uZS1waWVjZS1iYW5uZXIuanBnOi8IABIraHR0cHM6Ly9jZG4uZXhhbXBsZS5jb20vb25lLXBpZWNlLXRodW1iLmpwZw==';

Uint8List _bytes(String value) => Uint8List.fromList(base64Decode(value));

void main() {
  group('decodeProtobuf', () {
    test('decodes a paged list of anime summaries', () {
      final page = SamplePagedResult.fromJson(
        decodeProtobuf(
          _bytes(_animesPageProtobuf),
          pageSchema(sampleAnimeSummaryProtoSchema),
        ),
        SampleAnimeSummary.fromJson,
      );

      expect(page.data.single.title, "L'Attaque des Titans");
      expect(page.data.single.platforms, [
        SamplePlatform.CRUNCHYROLL,
        SamplePlatform.ANIMATION_DIGITAL_NETWORK,
      ]);
      expect(page.page, 1);
      expect(page.totalPages, 3);
      expect(page.totalElements, 3);
    });

    test('decodes nested anime detail with defaults and nullables', () {
      final anime = SampleAnimeDetail.fromJson(
        decodeProtobuf(
          _bytes(_animeDetailProtobuf),
          sampleAnimeDetailProtoSchema,
        ),
      );

      expect(
        anime.localizations.map((loc) => loc.title),
        contains('Le pirate au chapeau de paille'),
      );
      expect(anime.createdAt, DateTime(2025, 1, 1, 10));
      expect(anime.localizations, hasLength(2));
      expect(anime.platforms, hasLength(2));
      expect(anime.images.first.type, SampleImageType.BANNER);
      expect(anime.trailerUrl, isNull);
      expect(anime.ageRating, isNull);
      expect(anime.genres, isEmpty);
      expect(anime.platforms.first.url, isNull);
    });

    test('decodes packed repeated enums and skips unknown fields', () {
      final ts = utf8.encode('2025-01-01T10:00:00.000');
      final payload = Uint8List.fromList([
        0x0a, 0x04, ...utf8.encode('id-1'), // field 1: id
        0x12, 0x04, ...utf8.encode('Test'), // field 2: normalizedTitle
        0x1a, ts.length, ...ts, // field 3: createdAt
        0x22, ts.length, ...ts, // field 4: updatedAt
        0x52, 0x02, 0x00, 0x04, // field 10: packed genres [ACTION, FANTASY]
        0x78, 0x2a, // unknown varint field 15
        0x7a, 0x02, 0x68, 0x69, // unknown length-delimited field 15
      ]);

      final anime = SampleAnimeDetail.fromJson(
        decodeProtobuf(payload, sampleAnimeDetailProtoSchema),
      );

      expect(anime.id, 'id-1');
      expect(anime.genres, [SampleGenre.ACTION, SampleGenre.FANTASY]);
    });

    test('throws FormatException on truncated varint or field', () {
      expect(
        () => decodeProtobuf(
          Uint8List.fromList([0x08]),
          sampleReorderedProtoSchema,
        ),
        throwsFormatException,
      );
      expect(
        () => decodeProtobuf(
          Uint8List.fromList([0x0a, 0x10, 0x41]),
          sampleReorderedProtoSchema,
        ),
        throwsFormatException,
      );
    });
  });
}
