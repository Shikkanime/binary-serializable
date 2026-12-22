import 'dart:convert';

import 'package:binary_serializable/binary_serializable.dart';
import 'package:cbor/simple.dart';
import 'package:test/test.dart';

import 'fixtures/sample_models.dart';

const _animesPageCbor =
    'v2RkYXRhn79iaWR4JDAwMDAwMDAzLTExMTEtMTExMS0xMTExLTExMTExMTExMTExMWV0aXRsZXRMJ0F0dGFxdWUgZGVzIFRpdGFuc29ub3JtYWxpemVkVGl0bGVvQXR0YWNrIG9uIFRpdGFuaXBsYXRmb3Jtc59rQ1JVTkNIWVJPTEx4GUFOSU1BVElPTl9ESUdJVEFMX05FVFdPUkv/cWxvY2FsaXphdGlvbkNvdW50Av//ZHBhZ2UBZHNpemUBanRvdGFsUGFnZXMDbXRvdGFsRWxlbWVudHMD/w==';
const _animeDetailCbor =
    'v2JpZHgkMDAwMDAwMDEtMTExMS0xMTExLTExMTEtMTExMTExMTExMTExb25vcm1hbGl6ZWRUaXRsZWlPbmUgUGllY2VpY3JlYXRlZEF0cDIwMjUtMDEtMDFUMTA6MDBpdXBkYXRlZEF0cDIwMjUtMDYtMDFUMTI6MDBtbG9jYWxpemF0aW9uc5+/ZmxvY2FsZWVGUl9GUmV0aXRsZXgeTGUgcGlyYXRlIGF1IGNoYXBlYXUgZGUgcGFpbGxla2Rlc2NyaXB0aW9ub0dvbXUgR29tdSBubyBNaf+/ZmxvY2FsZWVFTl9VU2V0aXRsZWlPbmUgUGllY2VrZGVzY3JpcHRpb25vR29tdSBHb211IG5vIE1p//9pcGxhdGZvcm1zn79ocGxhdGZvcm1rQ1JVTkNIWVJPTExqcGxhdGZvcm1JZGQxMDAw/79ocGxhdGZvcm14GUFOSU1BVElPTl9ESUdJVEFMX05FVFdPUktqcGxhdGZvcm1JZGQxMDAx//9maW1hZ2Vzn79kdHlwZWZCQU5ORVJjdXJseCxodHRwczovL2Nkbi5leGFtcGxlLmNvbS9vbmUtcGllY2UtYmFubmVyLmpwZ/+/ZHR5cGVpVEhVTUJOQUlMY3VybHgraHR0cHM6Ly9jZG4uZXhhbXBsZS5jb20vb25lLXBpZWNlLXRodW1iLmpwZ////w==';

void main() {
  group('decodeCbor / normalizeCbor', () {
    test('decodes a paged list of anime summaries', () {
      final page = SamplePagedResult.fromJson(
        decodeCbor(base64Decode(_animesPageCbor)) as Map<String, dynamic>,
        SampleAnimeSummary.fromJson,
      );

      expect(page.data.single.normalizedTitle, 'Attack on Titan');
      expect(page.totalElements, 3);
    });

    test('decodes nested anime detail', () {
      final anime = SampleAnimeDetail.fromJson(
        decodeCbor(base64Decode(_animeDetailCbor)) as Map<String, dynamic>,
      );

      expect(
        anime.localizations.map((loc) => loc.title),
        contains('Le pirate au chapeau de paille'),
      );
      expect(anime.images, hasLength(2));
      expect(anime.localizations, hasLength(2));
    });

    test('normalizes non-string map keys recursively', () {
      final bytes = cbor.encode({
        1: 'root',
        2: [
          {3: true},
        ],
      });

      final normalized = decodeCbor(bytes);

      expect(normalized, {
        '1': 'root',
        '2': [
          {'3': true},
        ],
      });
    });
  });
}
