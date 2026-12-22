// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sample_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SampleImage _$SampleImageFromJson(Map<String, dynamic> json) => SampleImage(
  $enumDecode(
    _$SampleImageTypeEnumMap,
    json['type'],
    unknownValue: SampleImageType.unknown,
  ),
  json['url'] as String,
);

Map<String, dynamic> _$SampleImageToJson(SampleImage instance) =>
    <String, dynamic>{
      'type': _$SampleImageTypeEnumMap[instance.type]!,
      'url': instance.url,
    };

const _$SampleImageTypeEnumMap = {
  SampleImageType.THUMBNAIL: 'THUMBNAIL',
  SampleImageType.BANNER: 'BANNER',
  SampleImageType.unknown: 'unknown',
};

SampleLocalization _$SampleLocalizationFromJson(Map<String, dynamic> json) =>
    SampleLocalization(
      $enumDecode(
        _$SampleLocaleEnumMap,
        json['locale'],
        unknownValue: SampleLocale.unknown,
      ),
      json['title'] as String,
      json['description'] as String,
    );

Map<String, dynamic> _$SampleLocalizationToJson(SampleLocalization instance) =>
    <String, dynamic>{
      'locale': _$SampleLocaleEnumMap[instance.locale]!,
      'title': instance.title,
      'description': instance.description,
    };

const _$SampleLocaleEnumMap = {
  SampleLocale.JA_JP: 'JA_JP',
  SampleLocale.FR_FR: 'FR_FR',
  SampleLocale.EN_US: 'EN_US',
  SampleLocale.unknown: 'unknown',
};

SampleAnimePlatform _$SampleAnimePlatformFromJson(Map<String, dynamic> json) =>
    SampleAnimePlatform(
      $enumDecode(
        _$SamplePlatformEnumMap,
        json['platform'],
        unknownValue: SamplePlatform.unknown,
      ),
      json['platformId'] as String,
      json['url'] as String?,
    );

Map<String, dynamic> _$SampleAnimePlatformToJson(
  SampleAnimePlatform instance,
) => <String, dynamic>{
  'platform': _$SamplePlatformEnumMap[instance.platform]!,
  'platformId': instance.platformId,
  'url': instance.url,
};

const _$SamplePlatformEnumMap = {
  SamplePlatform.ANIMATION_DIGITAL_NETWORK: 'ANIMATION_DIGITAL_NETWORK',
  SamplePlatform.CRUNCHYROLL: 'CRUNCHYROLL',
  SamplePlatform.DISNEY_PLUS: 'DISNEY_PLUS',
  SamplePlatform.NETFLIX: 'NETFLIX',
  SamplePlatform.PRIME_VIDEO: 'PRIME_VIDEO',
  SamplePlatform.unknown: 'unknown',
};

SampleAnimeSummary _$SampleAnimeSummaryFromJson(Map<String, dynamic> json) =>
    SampleAnimeSummary(
      json['id'] as String,
      json['title'] as String,
      json['normalizedTitle'] as String,
      (json['platforms'] as List<dynamic>)
          .map(
            (e) => $enumDecode(
              _$SamplePlatformEnumMap,
              e,
              unknownValue: SamplePlatform.unknown,
            ),
          )
          .toList(),
      (json['localizationCount'] as num).toInt(),
    );

Map<String, dynamic> _$SampleAnimeSummaryToJson(SampleAnimeSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'normalizedTitle': instance.normalizedTitle,
      'platforms': instance.platforms
          .map((e) => _$SamplePlatformEnumMap[e]!)
          .toList(),
      'localizationCount': instance.localizationCount,
    };

SampleAnimeDetail _$SampleAnimeDetailFromJson(Map<String, dynamic> json) =>
    SampleAnimeDetail(
      json['id'] as String,
      json['normalizedTitle'] as String,
      DateTime.parse(json['createdAt'] as String),
      DateTime.parse(json['updatedAt'] as String),
      (json['localizations'] as List<dynamic>)
          .map((e) => SampleLocalization.fromJson(e as Map<String, dynamic>))
          .toList(),
      (json['platforms'] as List<dynamic>)
          .map((e) => SampleAnimePlatform.fromJson(e as Map<String, dynamic>))
          .toList(),
      (json['images'] as List<dynamic>)
          .map((e) => SampleImage.fromJson(e as Map<String, dynamic>))
          .toList(),
      trailerUrl: json['trailerUrl'] as String?,
      ageRating: $enumDecodeNullable(
        _$SampleAgeRatingEnumMap,
        json['ageRating'],
        unknownValue: SampleAgeRating.unknown,
      ),
      genres:
          (json['genres'] as List<dynamic>?)
              ?.map(
                (e) => $enumDecode(
                  _$SampleGenreEnumMap,
                  e,
                  unknownValue: SampleGenre.unknown,
                ),
              )
              .toList() ??
          const [],
    );

Map<String, dynamic> _$SampleAnimeDetailToJson(SampleAnimeDetail instance) =>
    <String, dynamic>{
      'id': instance.id,
      'normalizedTitle': instance.normalizedTitle,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'localizations': instance.localizations.map((e) => e.toJson()).toList(),
      'platforms': instance.platforms.map((e) => e.toJson()).toList(),
      'images': instance.images.map((e) => e.toJson()).toList(),
      'trailerUrl': instance.trailerUrl,
      'ageRating': _$SampleAgeRatingEnumMap[instance.ageRating],
      'genres': instance.genres.map((e) => _$SampleGenreEnumMap[e]!).toList(),
    };

const _$SampleAgeRatingEnumMap = {
  SampleAgeRating.ALL: 'ALL',
  SampleAgeRating.AGE_12: 'AGE_12',
  SampleAgeRating.AGE_16: 'AGE_16',
  SampleAgeRating.AGE_18: 'AGE_18',
  SampleAgeRating.unknown: 'unknown',
};

const _$SampleGenreEnumMap = {
  SampleGenre.ACTION: 'ACTION',
  SampleGenre.ADVENTURE: 'ADVENTURE',
  SampleGenre.COMEDY: 'COMEDY',
  SampleGenre.DRAMA: 'DRAMA',
  SampleGenre.FANTASY: 'FANTASY',
  SampleGenre.unknown: 'unknown',
};

SampleReordered _$SampleReorderedFromJson(Map<String, dynamic> json) =>
    SampleReordered(
      json['flag'] as bool,
      json['id'] as String,
      (json['count'] as num).toInt(),
    );

Map<String, dynamic> _$SampleReorderedToJson(SampleReordered instance) =>
    <String, dynamic>{
      'flag': instance.flag,
      'id': instance.id,
      'count': instance.count,
    };
