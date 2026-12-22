import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:json_annotation/json_annotation.dart';

import 'nested_external.dart';

part 'models.g.dart';

// ignore: constant_identifier_names
enum SamplePlatform {
  // ignore: constant_identifier_names
  ANIMATION_DIGITAL_NETWORK,
  // ignore: constant_identifier_names
  CRUNCHYROLL,
  // ignore: constant_identifier_names
  DISNEY_PLUS,
  // ignore: constant_identifier_names
  NETFLIX,
  // ignore: constant_identifier_names
  PRIME_VIDEO,
  unknown,
}

enum SampleLocale {
  @ProtoOrder(2)
  // ignore: constant_identifier_names
  JA_JP,
  @ProtoOrder(1)
  // ignore: constant_identifier_names
  FR_FR,
  @ProtoOrder(0)
  // ignore: constant_identifier_names
  EN_US,
  unknown,
}

// ignore: constant_identifier_names
enum SampleImageType { THUMBNAIL, BANNER, unknown }

// ignore: constant_identifier_names
enum SampleAgeRating { ALL, AGE_12, AGE_16, AGE_18, unknown }

// ignore: constant_identifier_names
enum SampleGenre { ACTION, ADVENTURE, COMEDY, DRAMA, FANTASY, unknown }

@BinarySerializable()
@ProtoMessage()
@JsonSerializable()
class SampleImage {
  @JsonKey(unknownEnumValue: SampleImageType.unknown)
  final SampleImageType type;
  final String url;

  const SampleImage(this.type, this.url);

  factory SampleImage.fromJson(Map<String, dynamic> json) =>
      _$SampleImageFromJson(json);
  Map<String, dynamic> toJson() => _$SampleImageToJson(this);

  factory SampleImage.fromProtobuf(Uint8List bytes) =>
      _$SampleImageFromProtobuf(bytes);
  Uint8List toProtobuf() => _$SampleImageToProtobuf(this);

  factory SampleImage.fromCbor(Uint8List bytes) => _$SampleImageFromCbor(bytes);
  Uint8List toCbor() => _$SampleImageToCbor(this);
}

@BinarySerializable()
@ProtoMessage()
@JsonSerializable()
class SampleLocalization {
  @JsonKey(unknownEnumValue: SampleLocale.unknown)
  final SampleLocale locale;
  final String title;
  final String description;

  const SampleLocalization(this.locale, this.title, this.description);

  factory SampleLocalization.fromJson(Map<String, dynamic> json) =>
      _$SampleLocalizationFromJson(json);
  Map<String, dynamic> toJson() => _$SampleLocalizationToJson(this);

  factory SampleLocalization.fromProtobuf(Uint8List bytes) =>
      _$SampleLocalizationFromProtobuf(bytes);
  Uint8List toProtobuf() => _$SampleLocalizationToProtobuf(this);

  factory SampleLocalization.fromCbor(Uint8List bytes) =>
      _$SampleLocalizationFromCbor(bytes);
  Uint8List toCbor() => _$SampleLocalizationToCbor(this);
}

@BinarySerializable()
@ProtoMessage()
@JsonSerializable()
class SampleAnimePlatform {
  @JsonKey(unknownEnumValue: SamplePlatform.unknown)
  final SamplePlatform platform;
  final String platformId;
  final String? url;

  const SampleAnimePlatform(this.platform, this.platformId, [this.url]);

  factory SampleAnimePlatform.fromJson(Map<String, dynamic> json) =>
      _$SampleAnimePlatformFromJson(json);
  Map<String, dynamic> toJson() => _$SampleAnimePlatformToJson(this);

  factory SampleAnimePlatform.fromProtobuf(Uint8List bytes) =>
      _$SampleAnimePlatformFromProtobuf(bytes);
  Uint8List toProtobuf() => _$SampleAnimePlatformToProtobuf(this);

  factory SampleAnimePlatform.fromCbor(Uint8List bytes) =>
      _$SampleAnimePlatformFromCbor(bytes);
  Uint8List toCbor() => _$SampleAnimePlatformToCbor(this);
}

@BinarySerializable()
@ProtoMessage()
@JsonSerializable()
class SampleAnimeSummary {
  final String id;
  final String title;
  final String normalizedTitle;
  @JsonKey(unknownEnumValue: SamplePlatform.unknown)
  final List<SamplePlatform> platforms;
  final int localizationCount;

  const SampleAnimeSummary(
    this.id,
    this.title,
    this.normalizedTitle,
    this.platforms,
    this.localizationCount,
  );

  factory SampleAnimeSummary.fromJson(Map<String, dynamic> json) =>
      _$SampleAnimeSummaryFromJson(json);
  Map<String, dynamic> toJson() => _$SampleAnimeSummaryToJson(this);

  factory SampleAnimeSummary.fromProtobuf(Uint8List bytes) =>
      _$SampleAnimeSummaryFromProtobuf(bytes);
  Uint8List toProtobuf() => _$SampleAnimeSummaryToProtobuf(this);

  factory SampleAnimeSummary.fromCbor(Uint8List bytes) =>
      _$SampleAnimeSummaryFromCbor(bytes);
  Uint8List toCbor() => _$SampleAnimeSummaryToCbor(this);
}

@BinarySerializable()
@ProtoMessage()
@JsonSerializable(explicitToJson: true)
class SampleAnimeDetail {
  final String id;
  final String normalizedTitle;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<SampleLocalization> localizations;
  final List<SampleAnimePlatform> platforms;
  final List<SampleImage> images;
  final String? trailerUrl;
  @JsonKey(unknownEnumValue: SampleAgeRating.unknown)
  final SampleAgeRating? ageRating;
  @JsonKey(unknownEnumValue: SampleGenre.unknown)
  final List<SampleGenre> genres;

  const SampleAnimeDetail(
    this.id,
    this.normalizedTitle,
    this.createdAt,
    this.updatedAt,
    this.localizations,
    this.platforms,
    this.images, {
    this.trailerUrl,
    this.ageRating,
    this.genres = const [],
  });

  factory SampleAnimeDetail.fromJson(Map<String, dynamic> json) =>
      _$SampleAnimeDetailFromJson(json);
  Map<String, dynamic> toJson() => _$SampleAnimeDetailToJson(this);

  factory SampleAnimeDetail.fromProtobuf(Uint8List bytes) =>
      _$SampleAnimeDetailFromProtobuf(bytes);
  Uint8List toProtobuf() => _$SampleAnimeDetailToProtobuf(this);

  factory SampleAnimeDetail.fromCbor(Uint8List bytes) =>
      _$SampleAnimeDetailFromCbor(bytes);
  Uint8List toCbor() => _$SampleAnimeDetailToCbor(this);
}

@BinarySerializable()
@ProtoMessage()
@JsonSerializable()
class SampleReordered {
  @ProtoNumber(3)
  final bool flag;
  @ProtoNumber(1)
  final String id;
  @ProtoNumber(2)
  final int count;

  const SampleReordered(this.flag, this.id, this.count);

  factory SampleReordered.fromJson(Map<String, dynamic> json) =>
      _$SampleReorderedFromJson(json);
  Map<String, dynamic> toJson() => _$SampleReorderedToJson(this);

  factory SampleReordered.fromProtobuf(Uint8List bytes) =>
      _$SampleReorderedFromProtobuf(bytes);
  Uint8List toProtobuf() => _$SampleReorderedToProtobuf(this);

  factory SampleReordered.fromCbor(Uint8List bytes) =>
      _$SampleReorderedFromCbor(bytes);
  Uint8List toCbor() => _$SampleReorderedToCbor(this);
}

@BinarySerializable()
class SampleRichMetrics {
  final double temperature;
  final double? nullableScore;
  @ProtoSigned()
  final int delta;
  @ProtoFixed()
  final int timestampFixed;
  final int negativeInt;
  final int? nullableInt;
  final bool? nullableBool;
  final Uint8List payloadBytes;
  final Uint8List? optionalBytes;
  final Map<String, int> counters;
  final Map<String, SampleImage> namedImages;
  @JsonKey(name: 'custom_wire_name')
  final String customName;
  final ExternalTag externalTag;
  final List<ExternalTag> tags;

  const SampleRichMetrics({
    required this.temperature,
    this.nullableScore,
    required this.delta,
    required this.timestampFixed,
    required this.negativeInt,
    this.nullableInt,
    this.nullableBool,
    required this.payloadBytes,
    this.optionalBytes,
    required this.counters,
    required this.namedImages,
    required this.customName,
    required this.externalTag,
    required this.tags,
  });

  factory SampleRichMetrics.fromProtobuf(Uint8List bytes) =>
      _$SampleRichMetricsFromProtobuf(bytes);
  Uint8List toProtobuf() => _$SampleRichMetricsToProtobuf(this);

  factory SampleRichMetrics.fromCbor(Uint8List bytes) =>
      _$SampleRichMetricsFromCbor(bytes);
  Uint8List toCbor() => _$SampleRichMetricsToCbor(this);
}

@BinarySerializable(genericArgumentFactories: true)
class SamplePagedResult<T> {
  final List<T> data;
  final int page;
  final int size;
  final int totalPages;
  final int totalElements;

  const SamplePagedResult(
    this.data,
    this.page,
    this.size,
    this.totalPages,
    this.totalElements,
  );

  factory SamplePagedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) => SamplePagedResult(
    (json['data'] as List<dynamic>)
        .map((item) => fromJsonT(item as Map<String, dynamic>))
        .toList(),
    (json['page'] as num).toInt(),
    (json['size'] as num).toInt(),
    (json['totalPages'] as num).toInt(),
    (json['totalElements'] as num).toInt(),
  );

  factory SamplePagedResult.fromProtobuf(
    Uint8List bytes,
    T Function(Uint8List) fromProtobufT,
  ) => _$SamplePagedResultFromProtobuf(bytes, fromProtobufT);

  Uint8List toProtobuf(Uint8List Function(T) toProtobufT) =>
      _$SamplePagedResultToProtobuf(this, toProtobufT);

  factory SamplePagedResult.fromCbor(
    Uint8List bytes,
    T Function(Uint8List) fromCborT,
  ) => _$SamplePagedResultFromCbor(bytes, fromCborT);

  Uint8List toCbor(Uint8List Function(T) toCborT) =>
      _$SamplePagedResultToCbor(this, toCborT);
}
