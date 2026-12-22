// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// _ProtoSchemaGenerator
// **************************************************************************

import 'package:binary_serializable/binary_serializable.dart';

/// Protobuf schema of SampleImage, mirroring the Kotlin DTO field order.
const sampleImageProtoSchema = ProtoSchema({
  1: ProtoField(
    'type',
    ProtoKind.enumeration,
    enumValues: ['THUMBNAIL', 'BANNER'],
  ),
  2: ProtoField('url', ProtoKind.string),
});

/// Protobuf schema of SampleLocalization, mirroring the Kotlin DTO field order.
const sampleLocalizationProtoSchema = ProtoSchema({
  1: ProtoField(
    'locale',
    ProtoKind.enumeration,
    enumValues: ['EN_US', 'FR_FR', 'JA_JP'],
  ),
  2: ProtoField('title', ProtoKind.string),
  3: ProtoField('description', ProtoKind.string),
});

/// Protobuf schema of SampleAnimePlatform, mirroring the Kotlin DTO field order.
const sampleAnimePlatformProtoSchema = ProtoSchema({
  1: ProtoField(
    'platform',
    ProtoKind.enumeration,
    enumValues: [
      'ANIMATION_DIGITAL_NETWORK',
      'CRUNCHYROLL',
      'DISNEY_PLUS',
      'NETFLIX',
      'PRIME_VIDEO',
    ],
  ),
  2: ProtoField('platformId', ProtoKind.string),
  3: ProtoField('url', ProtoKind.string, nullable: true),
});

/// Protobuf schema of SampleAnimeSummary, mirroring the Kotlin DTO field order.
const sampleAnimeSummaryProtoSchema = ProtoSchema({
  1: ProtoField('id', ProtoKind.string),
  2: ProtoField('title', ProtoKind.string),
  3: ProtoField('normalizedTitle', ProtoKind.string),
  4: ProtoField(
    'platforms',
    ProtoKind.enumeration,
    repeated: true,
    enumValues: [
      'ANIMATION_DIGITAL_NETWORK',
      'CRUNCHYROLL',
      'DISNEY_PLUS',
      'NETFLIX',
      'PRIME_VIDEO',
    ],
  ),
  5: ProtoField('localizationCount', ProtoKind.integer),
});

/// Protobuf schema of SampleAnimeDetail, mirroring the Kotlin DTO field order.
const sampleAnimeDetailProtoSchema = ProtoSchema({
  1: ProtoField('id', ProtoKind.string),
  2: ProtoField('normalizedTitle', ProtoKind.string),
  3: ProtoField('createdAt', ProtoKind.string),
  4: ProtoField('updatedAt', ProtoKind.string),
  5: ProtoField(
    'localizations',
    ProtoKind.message,
    repeated: true,
    message: sampleLocalizationProtoSchema,
  ),
  6: ProtoField(
    'platforms',
    ProtoKind.message,
    repeated: true,
    message: sampleAnimePlatformProtoSchema,
  ),
  7: ProtoField(
    'images',
    ProtoKind.message,
    repeated: true,
    message: sampleImageProtoSchema,
  ),
  8: ProtoField('trailerUrl', ProtoKind.string, nullable: true),
  9: ProtoField(
    'ageRating',
    ProtoKind.enumeration,
    nullable: true,
    enumValues: ['ALL', 'AGE_12', 'AGE_16', 'AGE_18'],
  ),
  10: ProtoField(
    'genres',
    ProtoKind.enumeration,
    repeated: true,
    enumValues: ['ACTION', 'ADVENTURE', 'COMEDY', 'DRAMA', 'FANTASY'],
  ),
});

/// Protobuf schema of SampleReordered, mirroring the Kotlin DTO field order.
const sampleReorderedProtoSchema = ProtoSchema({
  1: ProtoField('id', ProtoKind.string),
  2: ProtoField('count', ProtoKind.integer),
  3: ProtoField('flag', ProtoKind.boolean),
});
