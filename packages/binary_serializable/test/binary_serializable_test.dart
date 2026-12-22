import 'dart:convert';
import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:test/test.dart';

import 'fixtures/models.dart';
import 'fixtures/nested_external.dart';

// Real kotlinx.serialization wire payloads from shikkanime-core tests.
const _animesPageProtobuf =
    'ClMKJDAwMDAwMDAzLTExMTEtMTExMS0xMTExLTExMTExMTExMTExMRIUTCdBdHRhcXVlIGRlcyBUaXRhbnMaD0F0dGFjayBvbiBUaXRhbiABIAAoAhABGAEgAygD';
const _animeDetailProtobuf =
    'CiQwMDAwMDAwMS0xMTExLTExMTEtMTExMS0xMTExMTExMTExMTESCU9uZSBQaWVjZRoQMjAyNS0wMS0wMVQxMDowMCIQMjAyNS0wNi0wMVQxMjowMCozCAISHkxlIHBpcmF0ZSBhdSBjaGFwZWF1IGRlIHBhaWxsZRoPR29tdSBHb211IG5vIE1pKh4IARIJT25lIFBpZWNlGg9Hb211IEdvbXUgbm8gTWkyCAgBEgQxMDAwMggIABIEMTAwMTowCAESLGh0dHBzOi8vY2RuLmV4YW1wbGUuY29tL29uZS1waWVjZS1iYW5uZXIuanBnOi8IABIraHR0cHM6Ly9jZG4uZXhhbXBsZS5jb20vb25lLXBpZWNlLXRodW1iLmpwZw==';
const _animesPageCbor =
    'v2RkYXRhn79iaWR4JDAwMDAwMDAzLTExMTEtMTExMS0xMTExLTExMTExMTExMTExMWV0aXRsZXRMJ0F0dGFxdWUgZGVzIFRpdGFuc29ub3JtYWxpemVkVGl0bGVvQXR0YWNrIG9uIFRpdGFuaXBsYXRmb3Jtc59rQ1JVTkNIWVJPTEx4GUFOSU1BVElPTl9ESUdJVEFMX05FVFdPUkv/cWxvY2FsaXphdGlvbkNvdW50Av//ZHBhZ2UBZHNpemUBanRvdGFsUGFnZXMDbXRvdGFsRWxlbWVudHMD/w==';
const _animeDetailCbor =
    'v2JpZHgkMDAwMDAwMDEtMTExMS0xMTExLTExMTEtMTExMTExMTExMTExb25vcm1hbGl6ZWRUaXRsZWlPbmUgUGllY2VpY3JlYXRlZEF0cDIwMjUtMDEtMDFUMTA6MDBpdXBkYXRlZEF0cDIwMjUtMDYtMDFUMTI6MDBtbG9jYWxpemF0aW9uc5+/ZmxvY2FsZWVGUl9GUmV0aXRsZXgeTGUgcGlyYXRlIGF1IGNoYXBlYXUgZGUgcGFpbGxla2Rlc2NyaXB0aW9ub0dvbXUgR29tdSBubyBNaf+/ZmxvY2FsZWVFTl9VU2V0aXRsZWlPbmUgUGllY2VrZGVzY3JpcHRpb25vR29tdSBHb211IG5vIE1p//9pcGxhdGZvcm1zn79ocGxhdGZvcm1rQ1JVTkNIWVJPTExqcGxhdGZvcm1JZGQxMDAw/79ocGxhdGZvcm14GUFOSU1BVElPTl9ESUdJVEFMX05FVFdPUktqcGxhdGZvcm1JZGQxMDAx//9maW1hZ2Vzn79kdHlwZWZCQU5ORVJjdXJseCxodHRwczovL2Nkbi5leGFtcGxlLmNvbS9vbmUtcGllY2UtYmFubmVyLmpwZ/+/ZHR5cGVpVEhVTUJOQUlMY3VybHgraHR0cHM6Ly9jZG4uZXhhbXBsZS5jb20vb25lLXBpZWNlLXRodW1iLmpwZ////w==';

Uint8List _bytes(String b64) => Uint8List.fromList(base64Decode(b64));

SampleAnimeDetail _buildDetail() => SampleAnimeDetail(
  '00000001-1111-1111-1111-111111111111',
  'One Piece',
  DateTime(2025, 1, 1, 10),
  DateTime(2025, 6, 1, 12),
  const [
    SampleLocalization(
      SampleLocale.FR_FR,
      'Le pirate au chapeau de paille',
      'Gomu Gomu no Mi',
    ),
    SampleLocalization(SampleLocale.EN_US, 'One Piece', 'Gomu Gomu no Mi'),
  ],
  const [
    SampleAnimePlatform(
      SamplePlatform.CRUNCHYROLL,
      '1000',
      'https://cr.example.com',
    ),
    SampleAnimePlatform(SamplePlatform.ANIMATION_DIGITAL_NETWORK, '1001'),
  ],
  const [
    SampleImage(SampleImageType.BANNER, 'https://cdn.example.com/banner.jpg'),
    SampleImage(SampleImageType.THUMBNAIL, 'https://cdn.example.com/thumb.jpg'),
  ],
  trailerUrl: 'https://video.example.com/trailer',
  ageRating: SampleAgeRating.AGE_16,
  genres: const [SampleGenre.ACTION, SampleGenre.FANTASY],
);

void main() {
  group('real kotlinx.serialization wire compatibility', () {
    test('decodes Kotlin Protobuf anime page via generated factory', () {
      final page = SamplePagedResult.fromProtobuf(
        _bytes(_animesPageProtobuf),
        SampleAnimeSummary.fromProtobuf,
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

    test('decodes Kotlin Protobuf anime detail via generated factory', () {
      final anime = SampleAnimeDetail.fromProtobuf(
        _bytes(_animeDetailProtobuf),
      );

      expect(
        anime.localizations.map((loc) => loc.title),
        contains('Le pirate au chapeau de paille'),
      );
      expect(anime.createdAt, DateTime(2025, 1, 1, 10));
      expect(anime.images.first.type, SampleImageType.BANNER);
      expect(anime.trailerUrl, isNull);
      expect(anime.ageRating, isNull);
      expect(anime.genres, isEmpty);
      expect(anime.platforms.first.url, isNull);
    });

    test('decodes Kotlin CBOR anime page (indefinite-length) directly', () {
      final page = SamplePagedResult.fromCbor(
        _bytes(_animesPageCbor),
        SampleAnimeSummary.fromCbor,
      );

      expect(page.data.single.normalizedTitle, 'Attack on Titan');
      expect(page.data.single.platforms, [
        SamplePlatform.CRUNCHYROLL,
        SamplePlatform.ANIMATION_DIGITAL_NETWORK,
      ]);
      expect(page.totalElements, 3);
    });

    test('decodes Kotlin CBOR anime detail (indefinite-length) directly', () {
      final anime = SampleAnimeDetail.fromCbor(_bytes(_animeDetailCbor));

      expect(
        anime.localizations.map((loc) => loc.title),
        contains('Le pirate au chapeau de paille'),
      );
      expect(anime.images, hasLength(2));
      expect(anime.localizations, hasLength(2));
      expect(anime.createdAt, DateTime(2025, 1, 1, 10));
    });
  });

  group('bidirectional Protobuf & CBOR round-trips', () {
    test('round-trips SampleAnimeDetail and SamplePagedResult', () {
      final detail = _buildDetail();
      final page = SamplePagedResult([detail], 1, 20, 1, 1);

      final protoPage = SamplePagedResult.fromProtobuf(
        page.toProtobuf((d) => d.toProtobuf()),
        SampleAnimeDetail.fromProtobuf,
      );
      expect(protoPage.data.single.id, detail.id);
      expect(protoPage.data.single.ageRating, SampleAgeRating.AGE_16);
      expect(protoPage.data.single.genres, detail.genres);
      expect(protoPage.data.single.trailerUrl, detail.trailerUrl);
      expect(protoPage.data.single.createdAt, detail.createdAt);
      expect(
        protoPage.data.single.platforms.first.url,
        'https://cr.example.com',
      );
      expect(protoPage.data.single.platforms.last.url, isNull);

      final cborPage = SamplePagedResult.fromCbor(
        page.toCbor((d) => d.toCbor()),
        SampleAnimeDetail.fromCbor,
      );
      expect(cborPage.data.single.id, detail.id);
      expect(cborPage.data.single.ageRating, SampleAgeRating.AGE_16);
      expect(cborPage.data.single.genres, detail.genres);
      expect(cborPage.data.single.trailerUrl, detail.trailerUrl);
      expect(cborPage.data.single.createdAt, detail.createdAt);
      expect(
        cborPage.data.single.localizations.first.locale,
        SampleLocale.FR_FR,
      );
    });

    test('round-trips SampleReordered respecting @ProtoNumber', () {
      const model = SampleReordered(true, 'abc', 99);

      final fromProto = SampleReordered.fromProtobuf(model.toProtobuf());
      expect(fromProto.id, 'abc');
      expect(fromProto.count, 99);
      expect(fromProto.flag, isTrue);

      final fromCbor = SampleReordered.fromCbor(model.toCbor());
      expect(fromCbor.id, 'abc');
      expect(fromCbor.count, 99);
      expect(fromCbor.flag, isTrue);
    });

    test('round-trips SampleRichMetrics with all types (non-null & null)', () {
      final full = SampleRichMetrics(
        temperature: 21.75,
        nullableScore: 9.8,
        delta: -42,
        timestampFixed: 1735689600000,
        negativeInt: -9876543,
        nullableInt: 77,
        nullableBool: false,
        payloadBytes: Uint8List.fromList([0, 1, 127, 255]),
        optionalBytes: Uint8List.fromList([42, 43]),
        counters: const {'views': 123, 'likes': 45},
        namedImages: const {
          'hero': SampleImage(SampleImageType.BANNER, 'https://img/hero.jpg'),
        },
        customName: 'renamed-field',
        externalTag: const ExternalTag('env', 'prod'),
        tags: const [ExternalTag('a', '1'), ExternalTag('b', '2')],
      );

      for (final decoded in [
        SampleRichMetrics.fromProtobuf(full.toProtobuf()),
        SampleRichMetrics.fromCbor(full.toCbor()),
      ]) {
        expect(decoded.temperature, 21.75);
        expect(decoded.nullableScore, 9.8);
        expect(decoded.delta, -42);
        expect(decoded.timestampFixed, 1735689600000);
        expect(decoded.negativeInt, -9876543);
        expect(decoded.nullableInt, 77);
        expect(decoded.nullableBool, isFalse);
        expect(decoded.payloadBytes, Uint8List.fromList([0, 1, 127, 255]));
        expect(decoded.optionalBytes, Uint8List.fromList([42, 43]));
        expect(decoded.counters, {'views': 123, 'likes': 45});
        expect(decoded.namedImages['hero']?.url, 'https://img/hero.jpg');
        expect(decoded.customName, 'renamed-field');
        expect(decoded.externalTag.key, 'env');
        expect(decoded.externalTag.value, 'prod');
        expect(decoded.tags.map((t) => t.key), ['a', 'b']);
      }

      // Verify nullable fields stay null when omitted on wire.
      final sparse = SampleRichMetrics(
        temperature: 0.0,
        delta: 0,
        timestampFixed: 0,
        negativeInt: -1,
        payloadBytes: Uint8List(0),
        counters: const {},
        namedImages: const {},
        customName: 'x',
        externalTag: const ExternalTag('k', 'v'),
        tags: const [],
      );
      for (final decoded in [
        SampleRichMetrics.fromProtobuf(sparse.toProtobuf()),
        SampleRichMetrics.fromCbor(sparse.toCbor()),
      ]) {
        expect(decoded.nullableScore, isNull);
        expect(decoded.nullableInt, isNull);
        expect(decoded.nullableBool, isNull);
        expect(decoded.optionalBytes, isNull);
      }

      // Verify @JsonKey(name: 'custom_wire_name') is used on the CBOR wire.
      final cborReader = CborReader(sparse.toCbor());
      final keys = <String>[];
      cborReader.readMap((k) {
        keys.add(k);
        cborReader.skip();
      });
      expect(keys, contains('custom_wire_name'));
      expect(keys, isNot(contains('customName')));
    });

    test('handles packed repeated enums and skips unknown fields', () {
      final ts = utf8.encode('2025-01-01T10:00:00.000');
      final payload = Uint8List.fromList([
        0x0a, 0x04, ...utf8.encode('id-1'),
        0x12, 0x04, ...utf8.encode('Test'),
        0x1a, ts.length, ...ts,
        0x22, ts.length, ...ts,
        0x52, 0x02, 0x00, 0x04, // packed [ACTION, FANTASY]
        0x78, 0x2a, // unknown varint
        0x7a, 0x02, 0x68, 0x69, // unknown bytes
      ]);

      final anime = SampleAnimeDetail.fromProtobuf(payload);
      expect(anime.id, 'id-1');
      expect(anime.genres, [SampleGenre.ACTION, SampleGenre.FANTASY]);
    });
  });
}
