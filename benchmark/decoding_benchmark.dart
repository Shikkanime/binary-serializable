import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:binary_serializable/binary_serializable.dart';
import 'package:cbor/simple.dart';

import '../test/fixtures/sample_models.dart';
import '../test/fixtures/sample_models.proto.dart';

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

  // Encode payloads for all three formats.
  final summaryJson = Uint8List.fromList(utf8.encode(jsonEncode(summary)));
  final summaryCbor = Uint8List.fromList(cbor.encode(summary.toJson()));
  final summaryProto = _encodeSummaryProto(summary);

  final detailJson = Uint8List.fromList(utf8.encode(jsonEncode(detail)));
  final detailCbor = Uint8List.fromList(cbor.encode(detail.toJson()));
  final detailProto = _encodeDetailProto(detail);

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
  final largeCbor = Uint8List.fromList(
    cbor.encode({
      'data': largePage.data.map((d) => d.toJson()).toList(),
      'page': largePage.page,
      'size': largePage.size,
      'totalPages': largePage.totalPages,
      'totalElements': largePage.totalElements,
    }),
  );
  final largeProto = _encodePageDetailProto(largePage);
  final largeSchema = pageSchema(sampleAnimeDetailProtoSchema);

  // Sanity-check all 5 decoders produce equivalent data.
  _verify(
    summary,
    SampleAnimeSummary.fromJson(
      jsonDecode(utf8.decode(summaryJson)) as Map<String, dynamic>,
    ),
    SampleAnimeSummary.fromJson(
      decodeCbor(summaryCbor) as Map<String, dynamic>,
    ),
    SampleAnimeSummary.fromJson(
      decodeProtobuf(summaryProto, sampleAnimeSummaryProtoSchema),
    ),
    _directDecodeSummaryProto(summaryProto),
    _directDecodeSummaryCbor(summaryCbor),
  );
  _verifyDetail(
    detail,
    SampleAnimeDetail.fromJson(
      jsonDecode(utf8.decode(detailJson)) as Map<String, dynamic>,
    ),
    SampleAnimeDetail.fromJson(decodeCbor(detailCbor) as Map<String, dynamic>),
    SampleAnimeDetail.fromJson(
      decodeProtobuf(detailProto, sampleAnimeDetailProtoSchema),
    ),
    _directDecodeDetailProto(detailProto),
    _directDecodeDetailCbor(detailCbor),
  );
  final largeCheckDirectProto = _directDecodePageDetailProto(largeProto);
  final largeCheckDirectCbor = _directDecodePageDetailCbor(largeCbor);
  if (largeCheckDirectProto.data.length != 50 ||
      largeCheckDirectCbor.data.length != 50) {
    throw StateError('Large page sanity check failed.');
  }

  stdout.writeln('Dart VM ${Platform.version} on ${Platform.operatingSystem}');
  stdout.writeln('');

  _runWorkload(
    name: 'Small (1 SampleAnimeSummary)',
    iterations: 20000,
    jsonBytes: summaryJson,
    cborBytes: summaryCbor,
    protoBytes: summaryProto,
    decodeJson: () => SampleAnimeSummary.fromJson(
      jsonDecode(utf8.decode(summaryJson)) as Map<String, dynamic>,
    ),
    decodeCurrentCbor: () => SampleAnimeSummary.fromJson(
      decodeCbor(summaryCbor) as Map<String, dynamic>,
    ),
    decodeCurrentProto: () => SampleAnimeSummary.fromJson(
      decodeProtobuf(summaryProto, sampleAnimeSummaryProtoSchema),
    ),
    decodeDirectProto: () => _directDecodeSummaryProto(summaryProto),
    decodeDirectCbor: () => _directDecodeSummaryCbor(summaryCbor),
  );

  _runWorkload(
    name: 'Medium (1 SampleAnimeDetail)',
    iterations: 5000,
    jsonBytes: detailJson,
    cborBytes: detailCbor,
    protoBytes: detailProto,
    decodeJson: () => SampleAnimeDetail.fromJson(
      jsonDecode(utf8.decode(detailJson)) as Map<String, dynamic>,
    ),
    decodeCurrentCbor: () => SampleAnimeDetail.fromJson(
      decodeCbor(detailCbor) as Map<String, dynamic>,
    ),
    decodeCurrentProto: () => SampleAnimeDetail.fromJson(
      decodeProtobuf(detailProto, sampleAnimeDetailProtoSchema),
    ),
    decodeDirectProto: () => _directDecodeDetailProto(detailProto),
    decodeDirectCbor: () => _directDecodeDetailCbor(detailCbor),
  );

  _runWorkload(
    name: 'Large (SamplePagedResult, 50 SampleAnimeDetail)',
    iterations: 200,
    jsonBytes: largeJson,
    cborBytes: largeCbor,
    protoBytes: largeProto,
    decodeJson: () => SamplePagedResult.fromJson(
      jsonDecode(utf8.decode(largeJson)) as Map<String, dynamic>,
      SampleAnimeDetail.fromJson,
    ),
    decodeCurrentCbor: () => SamplePagedResult.fromJson(
      decodeCbor(largeCbor) as Map<String, dynamic>,
      SampleAnimeDetail.fromJson,
    ),
    decodeCurrentProto: () => SamplePagedResult.fromJson(
      decodeProtobuf(largeProto, largeSchema),
      SampleAnimeDetail.fromJson,
    ),
    decodeDirectProto: () => _directDecodePageDetailProto(largeProto),
    decodeDirectCbor: () => _directDecodePageDetailCbor(largeCbor),
  );

  stdout.writeln('=== Micro-breakdown: Large (50 SampleAnimeDetail) ===');
  _measure('CBOR pass 1 (cbor.decode)', 200, () => cbor.decode(largeCbor));
  final rawCborTree = cbor.decode(largeCbor);
  _measure(
    'CBOR pass 2 (normalizeCbor)',
    200,
    () => normalizeCbor(rawCborTree),
  );
  final normalizedCborMap = normalizeCbor(rawCborTree) as Map<String, dynamic>;
  _measure(
    'CBOR pass 3 (fromJson)',
    200,
    () => SamplePagedResult.fromJson(
      normalizedCborMap,
      SampleAnimeDetail.fromJson,
    ),
  );

  _measure(
    'Protobuf pass 1 (decodeProtobuf -> Map)',
    200,
    () => decodeProtobuf(largeProto, largeSchema),
  );
  final protoMap = decodeProtobuf(largeProto, largeSchema);
  _measure(
    'Protobuf pass 2 (fromJson)',
    200,
    () => SamplePagedResult.fromJson(protoMap, SampleAnimeDetail.fromJson),
  );
  _measure(
    'Direct Protobuf (1-pass zero-copy)',
    200,
    () => _directDecodePageDetailProto(largeProto),
  );
  _measure(
    'Direct Protobuf (1-pass, skip DateTime.parse)',
    200,
    () => _directDecodePageDetailProto(largeProto, skipDateParse: true),
  );
  _measure(
    'Direct CBOR (1-pass streaming)',
    200,
    () => _directDecodePageDetailCbor(largeCbor),
  );

  stdout.writeln('');
  stdout.writeln('=== Byte-slice copy microbenchmark (200x50 nested msgs) ===');
  final slices = List<int>.generate(256, (i) => i & 0xff);
  final uintBytes = Uint8List.fromList(slices);
  _measure('sublist + Uint8List.fromList (current)', 10000, () {
    final copy = Uint8List.fromList(uintBytes.sublist(16, 144));
    return copy.length;
  });
  _measure('Uint8List.sublistView (zero-copy)', 10000, () {
    final view = Uint8List.sublistView(uintBytes, 16, 144);
    return view.length;
  });
}

void _runWorkload({
  required String name,
  required int iterations,
  required Uint8List jsonBytes,
  required Uint8List cborBytes,
  required Uint8List protoBytes,
  required Object Function() decodeJson,
  required Object Function() decodeCurrentCbor,
  required Object Function() decodeCurrentProto,
  required Object Function() decodeDirectProto,
  required Object Function() decodeDirectCbor,
}) {
  stdout.writeln('=== $name ===');
  stdout.writeln(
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
    'CBOR current (cbor+normalize+fromJson)',
    iterations,
    decodeCurrentCbor,
    baselineUs: jsonUs,
  );
  _measure(
    'Protobuf current (decodeProtobuf+fromJson)',
    iterations,
    decodeCurrentProto,
    baselineUs: jsonUs,
  );
  _measure(
    'Protobuf direct (1-pass zero-copy)',
    iterations,
    decodeDirectProto,
    baselineUs: jsonUs,
  );
  _measure(
    'CBOR direct (1-pass streaming)',
    iterations,
    decodeDirectCbor,
    baselineUs: jsonUs,
  );
  stdout.writeln('');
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
  final ops = (1e6 / us).round();
  final ratio = baselineUs == null
      ? '1.00x (baseline)'
      : '${(us / baselineUs).toStringAsFixed(2)}x';
  // Prevent optimizing away benchmark body.
  if (sink == null && iterations < 0) stdout.writeln('');
  stdout.writeln(
    '  ${label.padRight(44)} ${us.toStringAsFixed(2).padLeft(9)} us/op | '
    '${ops.toString().padLeft(8)} ops/s | $ratio',
  );
  return us;
}

void _verify(
  SampleAnimeSummary expected,
  SampleAnimeSummary fromJson,
  SampleAnimeSummary fromCbor,
  SampleAnimeSummary fromProto,
  SampleAnimeSummary fromDirectProto,
  SampleAnimeSummary fromDirectCbor,
) {
  for (final actual in [
    fromJson,
    fromCbor,
    fromProto,
    fromDirectProto,
    fromDirectCbor,
  ]) {
    if (actual.id != expected.id ||
        actual.title != expected.title ||
        actual.normalizedTitle != expected.normalizedTitle ||
        actual.localizationCount != expected.localizationCount ||
        actual.platforms.length != expected.platforms.length) {
      throw StateError('Summary mismatch: ${actual.id}');
    }
  }
}

void _verifyDetail(
  SampleAnimeDetail expected,
  SampleAnimeDetail fromJson,
  SampleAnimeDetail fromCbor,
  SampleAnimeDetail fromProto,
  SampleAnimeDetail fromDirectProto,
  SampleAnimeDetail fromDirectCbor,
) {
  for (final actual in [
    fromJson,
    fromCbor,
    fromProto,
    fromDirectProto,
    fromDirectCbor,
  ]) {
    if (actual.id != expected.id ||
        actual.localizations.length != expected.localizations.length ||
        actual.platforms.length != expected.platforms.length ||
        actual.images.length != expected.images.length ||
        actual.ageRating != expected.ageRating ||
        actual.genres.length != expected.genres.length ||
        actual.createdAt != expected.createdAt) {
      throw StateError('Detail mismatch: ${actual.id}');
    }
  }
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

// ---------------------------------------------------------------------------
// Minimal Protobuf encoder for benchmark payloads (kotlinx.serialization order)
// ---------------------------------------------------------------------------

void _writeVarint(BytesBuilder out, int value) {
  var v = value;
  while (v >= 0x80) {
    out.addByte((v & 0x7f) | 0x80);
    v >>= 7;
  }
  out.addByte(v);
}

void _writeTag(BytesBuilder out, int field, int wireType) =>
    _writeVarint(out, (field << 3) | wireType);

void _writeString(BytesBuilder out, int field, String value) {
  final bytes = utf8.encode(value);
  _writeTag(out, field, 2);
  _writeVarint(out, bytes.length);
  out.add(bytes);
}

void _writeInt(BytesBuilder out, int field, int value) {
  _writeTag(out, field, 0);
  _writeVarint(out, value);
}

void _writeMessage(BytesBuilder out, int field, Uint8List payload) {
  _writeTag(out, field, 2);
  _writeVarint(out, payload.length);
  out.add(payload);
}

int _localeOrdinal(SampleLocale locale) => switch (locale) {
  SampleLocale.EN_US => 0,
  SampleLocale.FR_FR => 1,
  SampleLocale.JA_JP => 2,
  SampleLocale.unknown => 0,
};

Uint8List _encodeSummaryProto(SampleAnimeSummary s) {
  final out = BytesBuilder(copy: false);
  _writeString(out, 1, s.id);
  _writeString(out, 2, s.title);
  _writeString(out, 3, s.normalizedTitle);
  for (final p in s.platforms) {
    _writeInt(out, 4, p.index);
  }
  _writeInt(out, 5, s.localizationCount);
  return out.takeBytes();
}

Uint8List _encodeDetailProto(SampleAnimeDetail d) {
  final out = BytesBuilder(copy: false);
  _writeString(out, 1, d.id);
  _writeString(out, 2, d.normalizedTitle);
  _writeString(out, 3, d.createdAt.toIso8601String());
  _writeString(out, 4, d.updatedAt.toIso8601String());
  for (final loc in d.localizations) {
    final m = BytesBuilder(copy: false);
    _writeInt(m, 1, _localeOrdinal(loc.locale));
    _writeString(m, 2, loc.title);
    _writeString(m, 3, loc.description);
    _writeMessage(out, 5, m.takeBytes());
  }
  for (final p in d.platforms) {
    final m = BytesBuilder(copy: false);
    _writeInt(m, 1, p.platform.index);
    _writeString(m, 2, p.platformId);
    if (p.url != null) _writeString(m, 3, p.url!);
    _writeMessage(out, 6, m.takeBytes());
  }
  for (final img in d.images) {
    final m = BytesBuilder(copy: false);
    _writeInt(m, 1, img.type.index);
    _writeString(m, 2, img.url);
    _writeMessage(out, 7, m.takeBytes());
  }
  if (d.trailerUrl != null) _writeString(out, 8, d.trailerUrl!);
  if (d.ageRating != null) _writeInt(out, 9, d.ageRating!.index);
  for (final g in d.genres) {
    _writeInt(out, 10, g.index);
  }
  return out.takeBytes();
}

Uint8List _encodePageDetailProto(SamplePagedResult<SampleAnimeDetail> p) {
  final out = BytesBuilder(copy: false);
  for (final item in p.data) {
    _writeMessage(out, 1, _encodeDetailProto(item));
  }
  _writeInt(out, 2, p.page);
  _writeInt(out, 3, p.size);
  _writeInt(out, 4, p.totalPages);
  _writeInt(out, 5, p.totalElements);
  return out.takeBytes();
}

// ---------------------------------------------------------------------------
// Prototype 1: Zero-copy single-pass Protobuf decoder -> direct constructors
// ---------------------------------------------------------------------------

final _epoch = DateTime.fromMillisecondsSinceEpoch(0);
const _localeByWireOrdinal = [
  SampleLocale.EN_US,
  SampleLocale.FR_FR,
  SampleLocale.JA_JP,
];

class _ZeroCopyProtoReader {
  _ZeroCopyProtoReader(this._bytes);

  final Uint8List _bytes;
  int offset = 0;

  int readVarint() {
    var result = 0;
    var shift = 0;
    while (true) {
      final b = _bytes[offset++];
      result |= (b & 0x7f) << shift;
      if ((b & 0x80) == 0) return result;
      shift += 7;
    }
  }

  String readString() {
    final len = readVarint();
    final start = offset;
    offset += len;
    return utf8.decode(Uint8List.sublistView(_bytes, start, offset));
  }

  int pushLimit() {
    final len = readVarint();
    return offset + len;
  }

  void skip(int wireType) {
    switch (wireType) {
      case 0:
        readVarint();
      case 1:
        offset += 8;
      case 2:
        offset += readVarint();
      case 5:
        offset += 4;
    }
  }
}

SampleAnimeSummary _directDecodeSummaryProto(Uint8List bytes) {
  final r = _ZeroCopyProtoReader(bytes);
  return _readSummaryProto(r, bytes.length);
}

SampleAnimeSummary _readSummaryProto(_ZeroCopyProtoReader r, int end) {
  var id = '';
  var title = '';
  var normalizedTitle = '';
  final platforms = <SamplePlatform>[];
  var localizationCount = 0;

  while (r.offset < end) {
    final key = r.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        id = r.readString();
      case 2:
        title = r.readString();
      case 3:
        normalizedTitle = r.readString();
      case 4:
        final v = r.readVarint();
        platforms.add(
          v < SamplePlatform.values.length - 1
              ? SamplePlatform.values[v]
              : SamplePlatform.unknown,
        );
      case 5:
        localizationCount = r.readVarint();
      default:
        r.skip(wire);
    }
  }
  return SampleAnimeSummary(
    id,
    title,
    normalizedTitle,
    platforms,
    localizationCount,
  );
}

SampleAnimeDetail _directDecodeDetailProto(
  Uint8List bytes, {
  bool skipDateParse = false,
}) {
  final r = _ZeroCopyProtoReader(bytes);
  return _readDetailProto(r, bytes.length, skipDateParse: skipDateParse);
}

SampleAnimeDetail _readDetailProto(
  _ZeroCopyProtoReader r,
  int end, {
  bool skipDateParse = false,
}) {
  var id = '';
  var normalizedTitle = '';
  var createdAt = _epoch;
  var updatedAt = _epoch;
  final localizations = <SampleLocalization>[];
  final platforms = <SampleAnimePlatform>[];
  final images = <SampleImage>[];
  String? trailerUrl;
  SampleAgeRating? ageRating;
  final genres = <SampleGenre>[];

  while (r.offset < end) {
    final key = r.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        id = r.readString();
      case 2:
        normalizedTitle = r.readString();
      case 3:
        final raw = r.readString();
        if (!skipDateParse) createdAt = DateTime.parse(raw);
      case 4:
        final raw = r.readString();
        if (!skipDateParse) updatedAt = DateTime.parse(raw);
      case 5:
        final mEnd = r.pushLimit();
        var locale = SampleLocale.unknown;
        var title = '';
        var desc = '';
        while (r.offset < mEnd) {
          final mk = r.readVarint();
          switch (mk >> 3) {
            case 1:
              final ord = r.readVarint();
              locale = ord < _localeByWireOrdinal.length
                  ? _localeByWireOrdinal[ord]
                  : SampleLocale.unknown;
            case 2:
              title = r.readString();
            case 3:
              desc = r.readString();
            default:
              r.skip(mk & 7);
          }
        }
        localizations.add(SampleLocalization(locale, title, desc));
      case 6:
        final mEnd = r.pushLimit();
        var platform = SamplePlatform.unknown;
        var platformId = '';
        String? url;
        while (r.offset < mEnd) {
          final mk = r.readVarint();
          switch (mk >> 3) {
            case 1:
              final ord = r.readVarint();
              platform = ord < SamplePlatform.values.length - 1
                  ? SamplePlatform.values[ord]
                  : SamplePlatform.unknown;
            case 2:
              platformId = r.readString();
            case 3:
              url = r.readString();
            default:
              r.skip(mk & 7);
          }
        }
        platforms.add(SampleAnimePlatform(platform, platformId, url));
      case 7:
        final mEnd = r.pushLimit();
        var type = SampleImageType.unknown;
        var url = '';
        while (r.offset < mEnd) {
          final mk = r.readVarint();
          switch (mk >> 3) {
            case 1:
              final ord = r.readVarint();
              type = ord < SampleImageType.values.length - 1
                  ? SampleImageType.values[ord]
                  : SampleImageType.unknown;
            case 2:
              url = r.readString();
            default:
              r.skip(mk & 7);
          }
        }
        images.add(SampleImage(type, url));
      case 8:
        trailerUrl = r.readString();
      case 9:
        final ord = r.readVarint();
        ageRating = ord < SampleAgeRating.values.length - 1
            ? SampleAgeRating.values[ord]
            : SampleAgeRating.unknown;
      case 10:
        final ord = r.readVarint();
        genres.add(
          ord < SampleGenre.values.length - 1
              ? SampleGenre.values[ord]
              : SampleGenre.unknown,
        );
      default:
        r.skip(wire);
    }
  }
  return SampleAnimeDetail(
    id,
    normalizedTitle,
    createdAt,
    updatedAt,
    localizations,
    platforms,
    images,
    trailerUrl: trailerUrl,
    ageRating: ageRating,
    genres: genres,
  );
}

SamplePagedResult<SampleAnimeDetail> _directDecodePageDetailProto(
  Uint8List bytes, {
  bool skipDateParse = false,
}) {
  final r = _ZeroCopyProtoReader(bytes);
  final data = <SampleAnimeDetail>[];
  var page = 0;
  var size = 0;
  var totalPages = 0;
  var totalElements = 0;
  while (r.offset < bytes.length) {
    final key = r.readVarint();
    switch (key >> 3) {
      case 1:
        final mEnd = r.pushLimit();
        data.add(_readDetailProto(r, mEnd, skipDateParse: skipDateParse));
      case 2:
        page = r.readVarint();
      case 3:
        size = r.readVarint();
      case 4:
        totalPages = r.readVarint();
      case 5:
        totalElements = r.readVarint();
      default:
        r.skip(key & 7);
    }
  }
  return SamplePagedResult(data, page, size, totalPages, totalElements);
}

// ---------------------------------------------------------------------------
// Prototype 2: Streaming RFC 8949 CBOR reader -> direct constructors
// ---------------------------------------------------------------------------

class _StreamingCborReader {
  _StreamingCborReader(this._bytes);

  final Uint8List _bytes;
  int offset = 0;

  int readHead() => _bytes[offset++];

  int readArg(int additional) {
    if (additional < 24) return additional;
    if (additional == 24) return _bytes[offset++];
    if (additional == 25) {
      final v = (_bytes[offset] << 8) | _bytes[offset + 1];
      offset += 2;
      return v;
    }
    if (additional == 26) {
      final v =
          (_bytes[offset] << 24) |
          (_bytes[offset + 1] << 16) |
          (_bytes[offset + 2] << 8) |
          _bytes[offset + 3];
      offset += 4;
      return v;
    }
    var v = 0;
    for (var i = 0; i < 8; i++) {
      v = (v << 8) | _bytes[offset++];
    }
    return v;
  }

  int readInt() {
    final head = readHead();
    final major = head >> 5;
    final val = readArg(head & 0x1f);
    return major == 1 ? -1 - val : val;
  }

  String readString() {
    final head = readHead();
    final len = readArg(head & 0x1f);
    final start = offset;
    offset += len;
    return utf8.decode(Uint8List.sublistView(_bytes, start, offset));
  }

  String? readNullableString() {
    if (_bytes[offset] == 0xf6) {
      offset++;
      return null;
    }
    return readString();
  }

  int beginMap() => readArg(readHead() & 0x1f);

  int beginArray() => readArg(readHead() & 0x1f);

  void skip() {
    final head = readHead();
    final major = head >> 5;
    final add = head & 0x1f;
    switch (major) {
      case 0:
      case 1:
        readArg(add);
      case 2:
      case 3:
        offset += readArg(add);
      case 4:
        final n = readArg(add);
        for (var i = 0; i < n; i++) {
          skip();
        }
      case 5:
        final n = readArg(add);
        for (var i = 0; i < n * 2; i++) {
          skip();
        }
      case 6:
        readArg(add);
        skip();
      case 7:
        if (add == 25) offset += 2;
        if (add == 26) offset += 4;
        if (add == 27) offset += 8;
    }
  }
}

const _platformByName = {
  'ANIMATION_DIGITAL_NETWORK': SamplePlatform.ANIMATION_DIGITAL_NETWORK,
  'CRUNCHYROLL': SamplePlatform.CRUNCHYROLL,
  'DISNEY_PLUS': SamplePlatform.DISNEY_PLUS,
  'NETFLIX': SamplePlatform.NETFLIX,
  'PRIME_VIDEO': SamplePlatform.PRIME_VIDEO,
};
const _localeByName = {
  'EN_US': SampleLocale.EN_US,
  'FR_FR': SampleLocale.FR_FR,
  'JA_JP': SampleLocale.JA_JP,
};
const _imageTypeByName = {
  'BANNER': SampleImageType.BANNER,
  'THUMBNAIL': SampleImageType.THUMBNAIL,
};
const _ageRatingByName = {
  'ALL': SampleAgeRating.ALL,
  'AGE_12': SampleAgeRating.AGE_12,
  'AGE_16': SampleAgeRating.AGE_16,
  'AGE_18': SampleAgeRating.AGE_18,
};
const _genreByName = {
  'ACTION': SampleGenre.ACTION,
  'ADVENTURE': SampleGenre.ADVENTURE,
  'COMEDY': SampleGenre.COMEDY,
  'DRAMA': SampleGenre.DRAMA,
  'FANTASY': SampleGenre.FANTASY,
};

SampleAnimeSummary _directDecodeSummaryCbor(Uint8List bytes) {
  final r = _StreamingCborReader(bytes);
  final count = r.beginMap();
  var id = '';
  var title = '';
  var normalizedTitle = '';
  var platforms = <SamplePlatform>[];
  var localizationCount = 0;
  for (var i = 0; i < count; i++) {
    switch (r.readString()) {
      case 'id':
        id = r.readString();
      case 'title':
        title = r.readString();
      case 'normalizedTitle':
        normalizedTitle = r.readString();
      case 'platforms':
        final len = r.beginArray();
        platforms = List.generate(
          len,
          (_) => _platformByName[r.readString()] ?? SamplePlatform.unknown,
        );
      case 'localizationCount':
        localizationCount = r.readInt();
      default:
        r.skip();
    }
  }
  return SampleAnimeSummary(
    id,
    title,
    normalizedTitle,
    platforms,
    localizationCount,
  );
}

SampleAnimeDetail _directDecodeDetailCbor(Uint8List bytes) =>
    _readDetailCbor(_StreamingCborReader(bytes));

SampleAnimeDetail _readDetailCbor(_StreamingCborReader r) {
  final count = r.beginMap();
  var id = '';
  var normalizedTitle = '';
  var createdAt = _epoch;
  var updatedAt = _epoch;
  final localizations = <SampleLocalization>[];
  final platforms = <SampleAnimePlatform>[];
  final images = <SampleImage>[];
  String? trailerUrl;
  SampleAgeRating? ageRating;
  final genres = <SampleGenre>[];

  for (var i = 0; i < count; i++) {
    switch (r.readString()) {
      case 'id':
        id = r.readString();
      case 'normalizedTitle':
        normalizedTitle = r.readString();
      case 'createdAt':
        createdAt = DateTime.parse(r.readString());
      case 'updatedAt':
        updatedAt = DateTime.parse(r.readString());
      case 'localizations':
        final n = r.beginArray();
        for (var j = 0; j < n; j++) {
          final m = r.beginMap();
          var locale = SampleLocale.unknown;
          var title = '';
          var desc = '';
          for (var k = 0; k < m; k++) {
            switch (r.readString()) {
              case 'locale':
                locale = _localeByName[r.readString()] ?? SampleLocale.unknown;
              case 'title':
                title = r.readString();
              case 'description':
                desc = r.readString();
              default:
                r.skip();
            }
          }
          localizations.add(SampleLocalization(locale, title, desc));
        }
      case 'platforms':
        final n = r.beginArray();
        for (var j = 0; j < n; j++) {
          final m = r.beginMap();
          var platform = SamplePlatform.unknown;
          var platformId = '';
          String? url;
          for (var k = 0; k < m; k++) {
            switch (r.readString()) {
              case 'platform':
                platform =
                    _platformByName[r.readString()] ?? SamplePlatform.unknown;
              case 'platformId':
                platformId = r.readString();
              case 'url':
                url = r.readNullableString();
              default:
                r.skip();
            }
          }
          platforms.add(SampleAnimePlatform(platform, platformId, url));
        }
      case 'images':
        final n = r.beginArray();
        for (var j = 0; j < n; j++) {
          final m = r.beginMap();
          var type = SampleImageType.unknown;
          var url = '';
          for (var k = 0; k < m; k++) {
            switch (r.readString()) {
              case 'type':
                type =
                    _imageTypeByName[r.readString()] ?? SampleImageType.unknown;
              case 'url':
                url = r.readString();
              default:
                r.skip();
            }
          }
          images.add(SampleImage(type, url));
        }
      case 'trailerUrl':
        trailerUrl = r.readNullableString();
      case 'ageRating':
        final raw = r.readNullableString();
        ageRating = raw == null
            ? null
            : (_ageRatingByName[raw] ?? SampleAgeRating.unknown);
      case 'genres':
        final n = r.beginArray();
        for (var j = 0; j < n; j++) {
          genres.add(_genreByName[r.readString()] ?? SampleGenre.unknown);
        }
      default:
        r.skip();
    }
  }
  return SampleAnimeDetail(
    id,
    normalizedTitle,
    createdAt,
    updatedAt,
    localizations,
    platforms,
    images,
    trailerUrl: trailerUrl,
    ageRating: ageRating,
    genres: genres,
  );
}

SamplePagedResult<SampleAnimeDetail> _directDecodePageDetailCbor(
  Uint8List bytes,
) {
  final r = _StreamingCborReader(bytes);
  final count = r.beginMap();
  final data = <SampleAnimeDetail>[];
  var page = 0;
  var size = 0;
  var totalPages = 0;
  var totalElements = 0;
  for (var i = 0; i < count; i++) {
    switch (r.readString()) {
      case 'data':
        final n = r.beginArray();
        for (var j = 0; j < n; j++) {
          data.add(_readDetailCbor(r));
        }
      case 'page':
        page = r.readInt();
      case 'size':
        size = r.readInt();
      case 'totalPages':
        totalPages = r.readInt();
      case 'totalElements':
        totalElements = r.readInt();
      default:
        r.skip();
    }
  }
  return SamplePagedResult(data, page, size, totalPages, totalElements);
}
