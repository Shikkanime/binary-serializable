import 'package:binary_serializable/binary_serializable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'sample_models.g.dart';

// Mirrors Kotlin enum declaration order; `unknown` is excluded from wire values.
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

// Mirrors Kotlin enum with explicit @ProtoOrder ranks independent of Dart order.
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
}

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
}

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
}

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
}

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
}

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
}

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
}
