import 'dart:convert';
import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:cbor/simple.dart';

import '../test/fixtures/models.dart';
import '../test/fixtures/models.proto.dart';

/// Pure-Dart multi-runtime benchmark (runs on Dart VM JIT, Native AOT, and dart2js/Node V8).
dynamic normalizeCbor(dynamic value) => switch (value) {
  Map() => value.map<String, dynamic>(
    (key, nested) => MapEntry(key.toString(), normalizeCbor(nested)),
  ),
  List() => value.map(normalizeCbor).toList(),
  _ => value,
};

void main() {
  final summary = _buildSummary(0);
  final detail = _buildDetail(0);
  final largePage = SamplePagedResult<SampleAnimeDetail>(
    List.generate(50, _buildDetail),
    1,
    50,
    4,
    200,
  );

  // Payloads (generated encoders for Protobuf/CBOR, jsonEncode for JSON).
  final summaryJson = Uint8List.fromList(utf8.encode(jsonEncode(summary)));
  final summaryCbor = summary.toCbor();
  final summaryProto = summary.toProtobuf();

  final detailJson = Uint8List.fromList(utf8.encode(jsonEncode(detail)));
  final detailCbor = detail.toCbor();
  final detailProto = detail.toProtobuf();

  final largeJson = Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'data': largePage.data.map((d) => d.toJson()).toList(),
        'page': largePage.page,
        'size': largePage.size,
        'totalPages': largePage.totalPages,
        'totalElements': largePage.totalElements,
      }),
    ),
  );
  final largeCbor = largePage.toCbor((d) => d.toCbor());
  final largeProto = largePage.toProtobuf((d) => d.toProtobuf());
  final largeSchema = pageSchema(sampleAnimeDetailProtoSchema);

  // Sanity check that every decoder round-trips cleanly on this runtime.
  final summaryOk =
      SampleAnimeSummary.fromProtobuf(summaryProto).id == summary.id &&
      SampleAnimeSummary.fromCbor(summaryCbor).id == summary.id;
  final detailOk =
      SampleAnimeDetail.fromProtobuf(detailProto).createdAt ==
          detail.createdAt &&
      SampleAnimeDetail.fromCbor(detailCbor).createdAt == detail.createdAt;
  final pageOk =
      SamplePagedResult.fromProtobuf(
            largeProto,
            SampleAnimeDetail.fromProtobuf,
          ).data.length ==
          50 &&
      SamplePagedResult.fromCbor(
            largeCbor,
            SampleAnimeDetail.fromCbor,
          ).data.length ==
          50;
  if (!summaryOk || !detailOk || !pageOk) {
    throw StateError('Sanity check failed.');
  }

  final runtime = identical(1, 1.0) ? 'JS (dart2js)' : 'Dart VM / AOT';
  print('Runtime: $runtime');
  print('');

  _runDecodeWorkload(
    name: 'DECODE Small (1 SampleAnimeSummary, no DateTime)',
    iterations: 20000,
    jsonBytes: summaryJson,
    cborBytes: summaryCbor,
    protoBytes: summaryProto,
    decodeJson: () => SampleAnimeSummary.fromJson(
      jsonDecode(utf8.decode(summaryJson)) as Map<String, dynamic>,
    ),
    decodeLegacyCbor: () => SampleAnimeSummary.fromJson(
      normalizeCbor(cbor.decode(summaryCbor)) as Map<String, dynamic>,
    ),
    decodeLegacyProto: () => SampleAnimeSummary.fromJson(
      decodeProtobuf(summaryProto, sampleAnimeSummaryProtoSchema),
    ),
    decodeGeneratedCbor: () => SampleAnimeSummary.fromCbor(summaryCbor),
    decodeGeneratedProto: () => SampleAnimeSummary.fromProtobuf(summaryProto),
  );

  _runDecodeWorkload(
    name: 'DECODE Medium (1 SampleAnimeDetail, 2 DateTime)',
    iterations: 5000,
    jsonBytes: detailJson,
    cborBytes: detailCbor,
    protoBytes: detailProto,
    decodeJson: () => SampleAnimeDetail.fromJson(
      jsonDecode(utf8.decode(detailJson)) as Map<String, dynamic>,
    ),
    decodeLegacyCbor: () => SampleAnimeDetail.fromJson(
      normalizeCbor(cbor.decode(detailCbor)) as Map<String, dynamic>,
    ),
    decodeLegacyProto: () => SampleAnimeDetail.fromJson(
      decodeProtobuf(detailProto, sampleAnimeDetailProtoSchema),
    ),
    decodeGeneratedCbor: () => SampleAnimeDetail.fromCbor(detailCbor),
    decodeGeneratedProto: () => SampleAnimeDetail.fromProtobuf(detailProto),
  );

  _runDecodeWorkload(
    name:
        'DECODE Large (SamplePagedResult, 50 SampleAnimeDetail, 100 DateTime)',
    iterations: 200,
    jsonBytes: largeJson,
    cborBytes: largeCbor,
    protoBytes: largeProto,
    decodeJson: () => SamplePagedResult.fromJson(
      jsonDecode(utf8.decode(largeJson)) as Map<String, dynamic>,
      SampleAnimeDetail.fromJson,
    ),
    decodeLegacyCbor: () => SamplePagedResult.fromJson(
      normalizeCbor(cbor.decode(largeCbor)) as Map<String, dynamic>,
      SampleAnimeDetail.fromJson,
    ),
    decodeLegacyProto: () => SamplePagedResult.fromJson(
      decodeProtobuf(largeProto, largeSchema),
      SampleAnimeDetail.fromJson,
    ),
    decodeGeneratedCbor: () =>
        SamplePagedResult.fromCbor(largeCbor, SampleAnimeDetail.fromCbor),
    decodeGeneratedProto: () => SamplePagedResult.fromProtobuf(
      largeProto,
      SampleAnimeDetail.fromProtobuf,
    ),
  );

  print('=== ENCODE Large (SamplePagedResult, 50 SampleAnimeDetail) ===');
  final encJsonUs = _measure(
    'JSON (toJson + jsonEncode + utf8)',
    200,
    () => utf8.encode(
      jsonEncode({
        'data': largePage.data.map((d) => d.toJson()).toList(),
        'page': largePage.page,
        'size': largePage.size,
        'totalPages': largePage.totalPages,
        'totalElements': largePage.totalElements,
      }),
    ),
  );
  _measure(
    'CBOR generated (toCbor)',
    200,
    () => largePage.toCbor((d) => d.toCbor()),
    baselineUs: encJsonUs,
  );
  _measure(
    'Protobuf generated (toProtobuf)',
    200,
    () => largePage.toProtobuf((d) => d.toProtobuf()),
    baselineUs: encJsonUs,
  );
}

void _runDecodeWorkload({
  required String name,
  required int iterations,
  required Uint8List jsonBytes,
  required Uint8List cborBytes,
  required Uint8List protoBytes,
  required Object Function() decodeJson,
  required Object Function() decodeLegacyCbor,
  required Object Function() decodeLegacyProto,
  required Object Function() decodeGeneratedCbor,
  required Object Function() decodeGeneratedProto,
}) {
  print('=== $name ===');
  print(
    'Sizes: JSON=${jsonBytes.length} B | CBOR=${cborBytes.length} B '
    '(${(cborBytes.length * 100 / jsonBytes.length).toStringAsFixed(1)}%) | '
    'Protobuf=${protoBytes.length} B '
    '(${(protoBytes.length * 100 / jsonBytes.length).toStringAsFixed(1)}%)',
  );
  final jsonUs = _measure(
    'JSON (utf8+jsonDecode+fromJson)',
    iterations,
    decodeJson,
  );
  _measure(
    'CBOR legacy (package:cbor+normalize+fromJson)',
    iterations,
    decodeLegacyCbor,
    baselineUs: jsonUs,
  );
  _measure(
    'Protobuf legacy (decodeProtobuf+fromJson)',
    iterations,
    decodeLegacyProto,
    baselineUs: jsonUs,
  );
  _measure(
    'CBOR generated (1-pass streaming)',
    iterations,
    decodeGeneratedCbor,
    baselineUs: jsonUs,
  );
  _measure(
    'Protobuf generated (1-pass zero-copy)',
    iterations,
    decodeGeneratedProto,
    baselineUs: jsonUs,
  );
  print('');
}

double _measure(
  String label,
  int iterations,
  Object? Function() fn, {
  double? baselineUs,
}) {
  final warmup = (iterations ~/ 5).clamp(10, 500);
  Object? sink;
  for (var i = 0; i < warmup; i++) {
    sink = fn();
  }
  final sw = Stopwatch()..start();
  for (var i = 0; i < iterations; i++) {
    sink = fn();
  }
  sw.stop();
  final us = sw.elapsedMicroseconds / iterations;
  final ops = us == 0 ? 0 : (1e6 / us).round();
  final ratio = baselineUs == null
      ? '1.00x (baseline)'
      : '${(us / baselineUs).toStringAsFixed(2)}x';
  if (sink == null && iterations < 0) print('');
  print(
    '  ${label.padRight(46)} ${us.toStringAsFixed(2).padLeft(9)} us/op | '
    '${ops.toString().padLeft(8)} ops/s | $ratio',
  );
  return us;
}

SampleAnimeSummary _buildSummary(int i) => SampleAnimeSummary(
  '0000000${i % 10}-1111-1111-1111-111111111111',
  "L'Attaque des Titans #$i",
  'Attack on Titan #$i',
  const [SamplePlatform.CRUNCHYROLL, SamplePlatform.ANIMATION_DIGITAL_NETWORK],
  2,
);

SampleAnimeDetail _buildDetail(int i) => SampleAnimeDetail(
  '0000000${i % 10}-1111-1111-1111-111111111111',
  'One Piece #$i',
  DateTime(2025, 1, 1, 10),
  DateTime(2025, 6, 1, 12),
  const [
    SampleLocalization(
      SampleLocale.FR_FR,
      'Le pirate au chapeau de paille',
      'Gomu Gomu no Mi et son équipage à la recherche du One Piece.',
    ),
    SampleLocalization(
      SampleLocale.EN_US,
      'One Piece',
      'Monkey D. Luffy sails the Grand Line in search of the One Piece.',
    ),
  ],
  const [
    SampleAnimePlatform(
      SamplePlatform.CRUNCHYROLL,
      '1000',
      'https://crunchyroll.example.com/one-piece',
    ),
    SampleAnimePlatform(SamplePlatform.ANIMATION_DIGITAL_NETWORK, '1001'),
  ],
  const [
    SampleImage(
      SampleImageType.BANNER,
      'https://cdn.example.com/one-piece-banner.jpg',
    ),
    SampleImage(
      SampleImageType.THUMBNAIL,
      'https://cdn.example.com/one-piece-thumb.jpg',
    ),
  ],
  trailerUrl: 'https://video.example.com/trailer/$i',
  ageRating: SampleAgeRating.AGE_16,
  genres: const [
    SampleGenre.ACTION,
    SampleGenre.ADVENTURE,
    SampleGenre.FANTASY,
  ],
);
