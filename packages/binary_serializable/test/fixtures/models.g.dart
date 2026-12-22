// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// BinarySerializableGenerator
// **************************************************************************

SampleImage _$SampleImageFromProtobuf(Uint8List bytes) =>
    _$SampleImageReadProtobuf(ProtobufReader(bytes), bytes.length);

SampleImage _$SampleImageReadProtobuf(ProtobufReader reader, int end) {
  SampleImageType f0 = SampleImageType.unknown;
  String f1 = '';
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = switch (reader.readVarint()) {
          0 => SampleImageType.THUMBNAIL,
          1 => SampleImageType.BANNER,
          _ => SampleImageType.unknown,
        };
      case 2:
        f1 = reader.readString();
      default:
        reader.skip(wire);
    }
  }
  return SampleImage(f0, f1);
}

Uint8List _$SampleImageToProtobuf(SampleImage instance) {
  final writer = ProtobufWriter();
  _$SampleImageWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$SampleImageWriteProtobuf(ProtobufWriter writer, SampleImage instance) {
  writer.writeInt(1, switch (instance.type) {
    SampleImageType.THUMBNAIL => 0,
    SampleImageType.BANNER => 1,
    SampleImageType.unknown => 0,
  });
  writer.writeString(2, instance.url);
}

SampleImage _$SampleImageFromCbor(Uint8List bytes) =>
    _$SampleImageReadCbor(CborReader(bytes));

SampleImage _$SampleImageReadCbor(CborReader reader) {
  SampleImageType f0 = SampleImageType.unknown;
  String f1 = '';
  reader.readMap((key) {
    switch (key) {
      case 'type':
        f0 = switch (reader.readString()) {
          'THUMBNAIL' => SampleImageType.THUMBNAIL,
          'BANNER' => SampleImageType.BANNER,
          _ => SampleImageType.unknown,
        };
      case 'url':
        f1 = reader.readString();
      default:
        reader.skip();
    }
  });
  return SampleImage(f0, f1);
}

Uint8List _$SampleImageToCbor(SampleImage instance) {
  final writer = CborWriter();
  _$SampleImageWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$SampleImageWriteCbor(CborWriter writer, SampleImage instance) {
  writer.writeMapHeader(2);
  writer.writeString('type');
  writer.writeString(instance.type.name);
  writer.writeString('url');
  writer.writeString(instance.url);
}

SampleLocalization _$SampleLocalizationFromProtobuf(Uint8List bytes) =>
    _$SampleLocalizationReadProtobuf(ProtobufReader(bytes), bytes.length);

SampleLocalization _$SampleLocalizationReadProtobuf(
  ProtobufReader reader,
  int end,
) {
  SampleLocale f0 = SampleLocale.unknown;
  String f1 = '';
  String f2 = '';
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = switch (reader.readVarint()) {
          0 => SampleLocale.EN_US,
          1 => SampleLocale.FR_FR,
          2 => SampleLocale.JA_JP,
          _ => SampleLocale.unknown,
        };
      case 2:
        f1 = reader.readString();
      case 3:
        f2 = reader.readString();
      default:
        reader.skip(wire);
    }
  }
  return SampleLocalization(f0, f1, f2);
}

Uint8List _$SampleLocalizationToProtobuf(SampleLocalization instance) {
  final writer = ProtobufWriter();
  _$SampleLocalizationWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$SampleLocalizationWriteProtobuf(
  ProtobufWriter writer,
  SampleLocalization instance,
) {
  writer.writeInt(1, switch (instance.locale) {
    SampleLocale.EN_US => 0,
    SampleLocale.FR_FR => 1,
    SampleLocale.JA_JP => 2,
    SampleLocale.unknown => 0,
  });
  writer.writeString(2, instance.title);
  writer.writeString(3, instance.description);
}

SampleLocalization _$SampleLocalizationFromCbor(Uint8List bytes) =>
    _$SampleLocalizationReadCbor(CborReader(bytes));

SampleLocalization _$SampleLocalizationReadCbor(CborReader reader) {
  SampleLocale f0 = SampleLocale.unknown;
  String f1 = '';
  String f2 = '';
  reader.readMap((key) {
    switch (key) {
      case 'locale':
        f0 = switch (reader.readString()) {
          'EN_US' => SampleLocale.EN_US,
          'FR_FR' => SampleLocale.FR_FR,
          'JA_JP' => SampleLocale.JA_JP,
          _ => SampleLocale.unknown,
        };
      case 'title':
        f1 = reader.readString();
      case 'description':
        f2 = reader.readString();
      default:
        reader.skip();
    }
  });
  return SampleLocalization(f0, f1, f2);
}

Uint8List _$SampleLocalizationToCbor(SampleLocalization instance) {
  final writer = CborWriter();
  _$SampleLocalizationWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$SampleLocalizationWriteCbor(
  CborWriter writer,
  SampleLocalization instance,
) {
  writer.writeMapHeader(3);
  writer.writeString('locale');
  writer.writeString(instance.locale.name);
  writer.writeString('title');
  writer.writeString(instance.title);
  writer.writeString('description');
  writer.writeString(instance.description);
}

SampleAnimePlatform _$SampleAnimePlatformFromProtobuf(Uint8List bytes) =>
    _$SampleAnimePlatformReadProtobuf(ProtobufReader(bytes), bytes.length);

SampleAnimePlatform _$SampleAnimePlatformReadProtobuf(
  ProtobufReader reader,
  int end,
) {
  SamplePlatform f0 = SamplePlatform.unknown;
  String f1 = '';
  String? f2;
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = switch (reader.readVarint()) {
          0 => SamplePlatform.ANIMATION_DIGITAL_NETWORK,
          1 => SamplePlatform.CRUNCHYROLL,
          2 => SamplePlatform.DISNEY_PLUS,
          3 => SamplePlatform.NETFLIX,
          4 => SamplePlatform.PRIME_VIDEO,
          _ => SamplePlatform.unknown,
        };
      case 2:
        f1 = reader.readString();
      case 3:
        f2 = reader.readString();
      default:
        reader.skip(wire);
    }
  }
  return SampleAnimePlatform(f0, f1, f2);
}

Uint8List _$SampleAnimePlatformToProtobuf(SampleAnimePlatform instance) {
  final writer = ProtobufWriter();
  _$SampleAnimePlatformWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$SampleAnimePlatformWriteProtobuf(
  ProtobufWriter writer,
  SampleAnimePlatform instance,
) {
  writer.writeInt(1, switch (instance.platform) {
    SamplePlatform.ANIMATION_DIGITAL_NETWORK => 0,
    SamplePlatform.CRUNCHYROLL => 1,
    SamplePlatform.DISNEY_PLUS => 2,
    SamplePlatform.NETFLIX => 3,
    SamplePlatform.PRIME_VIDEO => 4,
    SamplePlatform.unknown => 0,
  });
  writer.writeString(2, instance.platformId);
  final v2 = instance.url;
  if (v2 != null) {
    writer.writeString(3, v2);
  }
}

SampleAnimePlatform _$SampleAnimePlatformFromCbor(Uint8List bytes) =>
    _$SampleAnimePlatformReadCbor(CborReader(bytes));

SampleAnimePlatform _$SampleAnimePlatformReadCbor(CborReader reader) {
  SamplePlatform f0 = SamplePlatform.unknown;
  String f1 = '';
  String? f2;
  reader.readMap((key) {
    switch (key) {
      case 'platform':
        f0 = switch (reader.readString()) {
          'ANIMATION_DIGITAL_NETWORK' =>
            SamplePlatform.ANIMATION_DIGITAL_NETWORK,
          'CRUNCHYROLL' => SamplePlatform.CRUNCHYROLL,
          'DISNEY_PLUS' => SamplePlatform.DISNEY_PLUS,
          'NETFLIX' => SamplePlatform.NETFLIX,
          'PRIME_VIDEO' => SamplePlatform.PRIME_VIDEO,
          _ => SamplePlatform.unknown,
        };
      case 'platformId':
        f1 = reader.readString();
      case 'url':
        if (reader.peekIsNull()) {
          reader.readNull();
          f2 = null;
        } else {
          f2 = reader.readString();
        }
      default:
        reader.skip();
    }
  });
  return SampleAnimePlatform(f0, f1, f2);
}

Uint8List _$SampleAnimePlatformToCbor(SampleAnimePlatform instance) {
  final writer = CborWriter();
  _$SampleAnimePlatformWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$SampleAnimePlatformWriteCbor(
  CborWriter writer,
  SampleAnimePlatform instance,
) {
  var count = 2;
  if (instance.url != null) count++;
  writer.writeMapHeader(count);
  writer.writeString('platform');
  writer.writeString(instance.platform.name);
  writer.writeString('platformId');
  writer.writeString(instance.platformId);
  final v2 = instance.url;
  if (v2 != null) {
    writer.writeString('url');
    writer.writeString(v2);
  }
}

SampleAnimeSummary _$SampleAnimeSummaryFromProtobuf(Uint8List bytes) =>
    _$SampleAnimeSummaryReadProtobuf(ProtobufReader(bytes), bytes.length);

SampleAnimeSummary _$SampleAnimeSummaryReadProtobuf(
  ProtobufReader reader,
  int end,
) {
  String f0 = '';
  String f1 = '';
  String f2 = '';
  final f3 = <SamplePlatform>[];
  int f4 = 0;
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = reader.readString();
      case 2:
        f1 = reader.readString();
      case 3:
        f2 = reader.readString();
      case 4:
        if (wire == 2) {
          final packedEnd = reader.pushLimit();
          while (reader.offset < packedEnd) {
            f3.add(switch (reader.readVarint()) {
              0 => SamplePlatform.ANIMATION_DIGITAL_NETWORK,
              1 => SamplePlatform.CRUNCHYROLL,
              2 => SamplePlatform.DISNEY_PLUS,
              3 => SamplePlatform.NETFLIX,
              4 => SamplePlatform.PRIME_VIDEO,
              _ => SamplePlatform.unknown,
            });
          }
        } else {
          f3.add(switch (reader.readVarint()) {
            0 => SamplePlatform.ANIMATION_DIGITAL_NETWORK,
            1 => SamplePlatform.CRUNCHYROLL,
            2 => SamplePlatform.DISNEY_PLUS,
            3 => SamplePlatform.NETFLIX,
            4 => SamplePlatform.PRIME_VIDEO,
            _ => SamplePlatform.unknown,
          });
        }
      case 5:
        f4 = reader.readVarint();
      default:
        reader.skip(wire);
    }
  }
  return SampleAnimeSummary(f0, f1, f2, f3, f4);
}

Uint8List _$SampleAnimeSummaryToProtobuf(SampleAnimeSummary instance) {
  final writer = ProtobufWriter();
  _$SampleAnimeSummaryWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$SampleAnimeSummaryWriteProtobuf(
  ProtobufWriter writer,
  SampleAnimeSummary instance,
) {
  writer.writeString(1, instance.id);
  writer.writeString(2, instance.title);
  writer.writeString(3, instance.normalizedTitle);
  for (final item in instance.platforms) {
    writer.writeInt(4, switch (item) {
      SamplePlatform.ANIMATION_DIGITAL_NETWORK => 0,
      SamplePlatform.CRUNCHYROLL => 1,
      SamplePlatform.DISNEY_PLUS => 2,
      SamplePlatform.NETFLIX => 3,
      SamplePlatform.PRIME_VIDEO => 4,
      SamplePlatform.unknown => 0,
    });
  }
  writer.writeInt(5, instance.localizationCount);
}

SampleAnimeSummary _$SampleAnimeSummaryFromCbor(Uint8List bytes) =>
    _$SampleAnimeSummaryReadCbor(CborReader(bytes));

SampleAnimeSummary _$SampleAnimeSummaryReadCbor(CborReader reader) {
  String f0 = '';
  String f1 = '';
  String f2 = '';
  final f3 = <SamplePlatform>[];
  int f4 = 0;
  reader.readMap((key) {
    switch (key) {
      case 'id':
        f0 = reader.readString();
      case 'title':
        f1 = reader.readString();
      case 'normalizedTitle':
        f2 = reader.readString();
      case 'platforms':
        reader.readArray(
          () => f3.add(switch (reader.readString()) {
            'ANIMATION_DIGITAL_NETWORK' =>
              SamplePlatform.ANIMATION_DIGITAL_NETWORK,
            'CRUNCHYROLL' => SamplePlatform.CRUNCHYROLL,
            'DISNEY_PLUS' => SamplePlatform.DISNEY_PLUS,
            'NETFLIX' => SamplePlatform.NETFLIX,
            'PRIME_VIDEO' => SamplePlatform.PRIME_VIDEO,
            _ => SamplePlatform.unknown,
          }),
        );
      case 'localizationCount':
        f4 = reader.readInt();
      default:
        reader.skip();
    }
  });
  return SampleAnimeSummary(f0, f1, f2, f3, f4);
}

Uint8List _$SampleAnimeSummaryToCbor(SampleAnimeSummary instance) {
  final writer = CborWriter();
  _$SampleAnimeSummaryWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$SampleAnimeSummaryWriteCbor(
  CborWriter writer,
  SampleAnimeSummary instance,
) {
  writer.writeMapHeader(5);
  writer.writeString('id');
  writer.writeString(instance.id);
  writer.writeString('title');
  writer.writeString(instance.title);
  writer.writeString('normalizedTitle');
  writer.writeString(instance.normalizedTitle);
  writer.writeString('platforms');
  writer.writeArrayHeader(instance.platforms.length);
  for (final item in instance.platforms) {
    writer.writeString(item.name);
  }
  writer.writeString('localizationCount');
  writer.writeInt(instance.localizationCount);
}

SampleAnimeDetail _$SampleAnimeDetailFromProtobuf(Uint8List bytes) =>
    _$SampleAnimeDetailReadProtobuf(ProtobufReader(bytes), bytes.length);

SampleAnimeDetail _$SampleAnimeDetailReadProtobuf(
  ProtobufReader reader,
  int end,
) {
  String f0 = '';
  String f1 = '';
  DateTime f2 = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime f3 = DateTime.fromMillisecondsSinceEpoch(0);
  final f4 = <SampleLocalization>[];
  final f5 = <SampleAnimePlatform>[];
  final f6 = <SampleImage>[];
  String? f7;
  SampleAgeRating? f8;
  final f9 = <SampleGenre>[];
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = reader.readString();
      case 2:
        f1 = reader.readString();
      case 3:
        f2 = reader.readDateTime();
      case 4:
        f3 = reader.readDateTime();
      case 5:
        f4.add(_$SampleLocalizationReadProtobuf(reader, reader.pushLimit()));
      case 6:
        f5.add(_$SampleAnimePlatformReadProtobuf(reader, reader.pushLimit()));
      case 7:
        f6.add(_$SampleImageReadProtobuf(reader, reader.pushLimit()));
      case 8:
        f7 = reader.readString();
      case 9:
        f8 = switch (reader.readVarint()) {
          0 => SampleAgeRating.ALL,
          1 => SampleAgeRating.AGE_12,
          2 => SampleAgeRating.AGE_16,
          3 => SampleAgeRating.AGE_18,
          _ => SampleAgeRating.unknown,
        };
      case 10:
        if (wire == 2) {
          final packedEnd = reader.pushLimit();
          while (reader.offset < packedEnd) {
            f9.add(switch (reader.readVarint()) {
              0 => SampleGenre.ACTION,
              1 => SampleGenre.ADVENTURE,
              2 => SampleGenre.COMEDY,
              3 => SampleGenre.DRAMA,
              4 => SampleGenre.FANTASY,
              _ => SampleGenre.unknown,
            });
          }
        } else {
          f9.add(switch (reader.readVarint()) {
            0 => SampleGenre.ACTION,
            1 => SampleGenre.ADVENTURE,
            2 => SampleGenre.COMEDY,
            3 => SampleGenre.DRAMA,
            4 => SampleGenre.FANTASY,
            _ => SampleGenre.unknown,
          });
        }
      default:
        reader.skip(wire);
    }
  }
  return SampleAnimeDetail(
    f0,
    f1,
    f2,
    f3,
    f4,
    f5,
    f6,
    trailerUrl: f7,
    ageRating: f8,
    genres: f9,
  );
}

Uint8List _$SampleAnimeDetailToProtobuf(SampleAnimeDetail instance) {
  final writer = ProtobufWriter();
  _$SampleAnimeDetailWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$SampleAnimeDetailWriteProtobuf(
  ProtobufWriter writer,
  SampleAnimeDetail instance,
) {
  writer.writeString(1, instance.id);
  writer.writeString(2, instance.normalizedTitle);
  writer.writeDateTime(3, instance.createdAt);
  writer.writeDateTime(4, instance.updatedAt);
  for (final item in instance.localizations) {
    writer.writeNested(
      5,
      (nested) => _$SampleLocalizationWriteProtobuf(nested, item),
    );
  }
  for (final item in instance.platforms) {
    writer.writeNested(
      6,
      (nested) => _$SampleAnimePlatformWriteProtobuf(nested, item),
    );
  }
  for (final item in instance.images) {
    writer.writeNested(7, (nested) => _$SampleImageWriteProtobuf(nested, item));
  }
  final v7 = instance.trailerUrl;
  if (v7 != null) {
    writer.writeString(8, v7);
  }
  final v8 = instance.ageRating;
  if (v8 != null) {
    writer.writeInt(9, switch (v8) {
      SampleAgeRating.ALL => 0,
      SampleAgeRating.AGE_12 => 1,
      SampleAgeRating.AGE_16 => 2,
      SampleAgeRating.AGE_18 => 3,
      SampleAgeRating.unknown => 0,
    });
  }
  for (final item in instance.genres) {
    writer.writeInt(10, switch (item) {
      SampleGenre.ACTION => 0,
      SampleGenre.ADVENTURE => 1,
      SampleGenre.COMEDY => 2,
      SampleGenre.DRAMA => 3,
      SampleGenre.FANTASY => 4,
      SampleGenre.unknown => 0,
    });
  }
}

SampleAnimeDetail _$SampleAnimeDetailFromCbor(Uint8List bytes) =>
    _$SampleAnimeDetailReadCbor(CborReader(bytes));

SampleAnimeDetail _$SampleAnimeDetailReadCbor(CborReader reader) {
  String f0 = '';
  String f1 = '';
  DateTime f2 = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime f3 = DateTime.fromMillisecondsSinceEpoch(0);
  final f4 = <SampleLocalization>[];
  final f5 = <SampleAnimePlatform>[];
  final f6 = <SampleImage>[];
  String? f7;
  SampleAgeRating? f8;
  final f9 = <SampleGenre>[];
  reader.readMap((key) {
    switch (key) {
      case 'id':
        f0 = reader.readString();
      case 'normalizedTitle':
        f1 = reader.readString();
      case 'createdAt':
        f2 = reader.readDateTime();
      case 'updatedAt':
        f3 = reader.readDateTime();
      case 'localizations':
        reader.readArray(() => f4.add(_$SampleLocalizationReadCbor(reader)));
      case 'platforms':
        reader.readArray(() => f5.add(_$SampleAnimePlatformReadCbor(reader)));
      case 'images':
        reader.readArray(() => f6.add(_$SampleImageReadCbor(reader)));
      case 'trailerUrl':
        if (reader.peekIsNull()) {
          reader.readNull();
          f7 = null;
        } else {
          f7 = reader.readString();
        }
      case 'ageRating':
        if (reader.peekIsNull()) {
          reader.readNull();
          f8 = null;
        } else {
          f8 = switch (reader.readString()) {
            'ALL' => SampleAgeRating.ALL,
            'AGE_12' => SampleAgeRating.AGE_12,
            'AGE_16' => SampleAgeRating.AGE_16,
            'AGE_18' => SampleAgeRating.AGE_18,
            _ => SampleAgeRating.unknown,
          };
        }
      case 'genres':
        reader.readArray(
          () => f9.add(switch (reader.readString()) {
            'ACTION' => SampleGenre.ACTION,
            'ADVENTURE' => SampleGenre.ADVENTURE,
            'COMEDY' => SampleGenre.COMEDY,
            'DRAMA' => SampleGenre.DRAMA,
            'FANTASY' => SampleGenre.FANTASY,
            _ => SampleGenre.unknown,
          }),
        );
      default:
        reader.skip();
    }
  });
  return SampleAnimeDetail(
    f0,
    f1,
    f2,
    f3,
    f4,
    f5,
    f6,
    trailerUrl: f7,
    ageRating: f8,
    genres: f9,
  );
}

Uint8List _$SampleAnimeDetailToCbor(SampleAnimeDetail instance) {
  final writer = CborWriter();
  _$SampleAnimeDetailWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$SampleAnimeDetailWriteCbor(
  CborWriter writer,
  SampleAnimeDetail instance,
) {
  var count = 8;
  if (instance.trailerUrl != null) count++;
  if (instance.ageRating != null) count++;
  writer.writeMapHeader(count);
  writer.writeString('id');
  writer.writeString(instance.id);
  writer.writeString('normalizedTitle');
  writer.writeString(instance.normalizedTitle);
  writer.writeString('createdAt');
  writer.writeDateTime(instance.createdAt);
  writer.writeString('updatedAt');
  writer.writeDateTime(instance.updatedAt);
  writer.writeString('localizations');
  writer.writeArrayHeader(instance.localizations.length);
  for (final item in instance.localizations) {
    _$SampleLocalizationWriteCbor(writer, item);
  }
  writer.writeString('platforms');
  writer.writeArrayHeader(instance.platforms.length);
  for (final item in instance.platforms) {
    _$SampleAnimePlatformWriteCbor(writer, item);
  }
  writer.writeString('images');
  writer.writeArrayHeader(instance.images.length);
  for (final item in instance.images) {
    _$SampleImageWriteCbor(writer, item);
  }
  final v7 = instance.trailerUrl;
  if (v7 != null) {
    writer.writeString('trailerUrl');
    writer.writeString(v7);
  }
  final v8 = instance.ageRating;
  if (v8 != null) {
    writer.writeString('ageRating');
    writer.writeString(v8.name);
  }
  writer.writeString('genres');
  writer.writeArrayHeader(instance.genres.length);
  for (final item in instance.genres) {
    writer.writeString(item.name);
  }
}

SampleReordered _$SampleReorderedFromProtobuf(Uint8List bytes) =>
    _$SampleReorderedReadProtobuf(ProtobufReader(bytes), bytes.length);

SampleReordered _$SampleReorderedReadProtobuf(ProtobufReader reader, int end) {
  String f0 = '';
  int f1 = 0;
  bool f2 = false;
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = reader.readString();
      case 2:
        f1 = reader.readVarint();
      case 3:
        f2 = reader.readBool();
      default:
        reader.skip(wire);
    }
  }
  return SampleReordered(f2, f0, f1);
}

Uint8List _$SampleReorderedToProtobuf(SampleReordered instance) {
  final writer = ProtobufWriter();
  _$SampleReorderedWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$SampleReorderedWriteProtobuf(
  ProtobufWriter writer,
  SampleReordered instance,
) {
  writer.writeString(1, instance.id);
  writer.writeInt(2, instance.count);
  writer.writeBool(3, instance.flag);
}

SampleReordered _$SampleReorderedFromCbor(Uint8List bytes) =>
    _$SampleReorderedReadCbor(CborReader(bytes));

SampleReordered _$SampleReorderedReadCbor(CborReader reader) {
  String f0 = '';
  int f1 = 0;
  bool f2 = false;
  reader.readMap((key) {
    switch (key) {
      case 'id':
        f0 = reader.readString();
      case 'count':
        f1 = reader.readInt();
      case 'flag':
        f2 = reader.readBool();
      default:
        reader.skip();
    }
  });
  return SampleReordered(f2, f0, f1);
}

Uint8List _$SampleReorderedToCbor(SampleReordered instance) {
  final writer = CborWriter();
  _$SampleReorderedWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$SampleReorderedWriteCbor(CborWriter writer, SampleReordered instance) {
  writer.writeMapHeader(3);
  writer.writeString('id');
  writer.writeString(instance.id);
  writer.writeString('count');
  writer.writeInt(instance.count);
  writer.writeString('flag');
  writer.writeBool(instance.flag);
}

SampleRichMetrics _$SampleRichMetricsFromProtobuf(Uint8List bytes) =>
    _$SampleRichMetricsReadProtobuf(ProtobufReader(bytes), bytes.length);

SampleRichMetrics _$SampleRichMetricsReadProtobuf(
  ProtobufReader reader,
  int end,
) {
  double f0 = 0.0;
  double? f1;
  int f2 = 0;
  int f3 = 0;
  int f4 = 0;
  int? f5;
  bool? f6;
  Uint8List f7 = Uint8List(0);
  Uint8List? f8;
  final f9 = <String, int>{};
  final f10 = <String, SampleImage>{};
  String f11 = '';
  ExternalTag? f12;
  final f13 = <ExternalTag>[];
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = wire == 5 ? reader.readFloat() : reader.readDouble();
      case 2:
        f1 = wire == 5 ? reader.readFloat() : reader.readDouble();
      case 3:
        f2 = reader.readZigZagInt();
      case 4:
        f3 = reader.readFixed64();
      case 5:
        f4 = reader.readVarint();
      case 6:
        f5 = reader.readVarint();
      case 7:
        f6 = reader.readBool();
      case 8:
        f7 = reader.readBytes();
      case 9:
        f8 = reader.readBytes();
      case 10:
        final mEnd = reader.pushLimit();
        var mapKey = '';
        var mapVal = 0;
        while (reader.offset < mEnd) {
          final mk = reader.readVarint();
          switch (mk >> 3) {
            case 1:
              mapKey = reader.readString();
            case 2:
              mapVal = reader.readVarint();
            default:
              reader.skip(mk & 7);
          }
        }
        f9[mapKey] = mapVal;
      case 11:
        final mEnd = reader.pushLimit();
        var mapKey = '';
        SampleImage? mapVal;
        while (reader.offset < mEnd) {
          final mk = reader.readVarint();
          switch (mk >> 3) {
            case 1:
              mapKey = reader.readString();
            case 2:
              mapVal = _$SampleImageReadProtobuf(reader, reader.pushLimit());
            default:
              reader.skip(mk & 7);
          }
        }
        if (mapVal != null) f10[mapKey] = mapVal;
      case 12:
        f11 = reader.readString();
      case 13:
        f12 = ExternalTag.fromProtobuf(reader.readBytesView());
      case 14:
        f13.add(ExternalTag.fromProtobuf(reader.readBytesView()));
      default:
        reader.skip(wire);
    }
  }
  return SampleRichMetrics(
    temperature: f0,
    nullableScore: f1,
    delta: f2,
    timestampFixed: f3,
    negativeInt: f4,
    nullableInt: f5,
    nullableBool: f6,
    payloadBytes: f7,
    optionalBytes: f8,
    counters: f9,
    namedImages: f10,
    customName: f11,
    externalTag:
        f12 ??
        (throw const FormatException('Missing required field "externalTag"')),
    tags: f13,
  );
}

Uint8List _$SampleRichMetricsToProtobuf(SampleRichMetrics instance) {
  final writer = ProtobufWriter();
  _$SampleRichMetricsWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$SampleRichMetricsWriteProtobuf(
  ProtobufWriter writer,
  SampleRichMetrics instance,
) {
  writer.writeDouble(1, instance.temperature);
  final v1 = instance.nullableScore;
  if (v1 != null) {
    writer.writeDouble(2, v1);
  }
  writer.writeSignedInt(3, instance.delta);
  writer.writeFixedInt(4, instance.timestampFixed);
  writer.writeInt(5, instance.negativeInt);
  final v5 = instance.nullableInt;
  if (v5 != null) {
    writer.writeInt(6, v5);
  }
  final v6 = instance.nullableBool;
  if (v6 != null) {
    writer.writeBool(7, v6);
  }
  writer.writeBytes(8, instance.payloadBytes);
  final v8 = instance.optionalBytes;
  if (v8 != null) {
    writer.writeBytes(9, v8);
  }
  for (final entry in instance.counters.entries) {
    writer.writeNested(10, (nested) {
      nested.writeString(1, entry.key);
      nested.writeInt(2, entry.value);
    });
  }
  for (final entry in instance.namedImages.entries) {
    writer.writeNested(11, (nested) {
      nested.writeString(1, entry.key);
      nested.writeNested(
        2,
        (nested) => _$SampleImageWriteProtobuf(nested, entry.value),
      );
    });
  }
  writer.writeString(12, instance.customName);
  writer.writeRawMessage(13, instance.externalTag.toProtobuf());
  for (final item in instance.tags) {
    writer.writeRawMessage(14, item.toProtobuf());
  }
}

SampleRichMetrics _$SampleRichMetricsFromCbor(Uint8List bytes) =>
    _$SampleRichMetricsReadCbor(CborReader(bytes));

SampleRichMetrics _$SampleRichMetricsReadCbor(CborReader reader) {
  double f0 = 0.0;
  double? f1;
  int f2 = 0;
  int f3 = 0;
  int f4 = 0;
  int? f5;
  bool? f6;
  Uint8List f7 = Uint8List(0);
  Uint8List? f8;
  final f9 = <String, int>{};
  final f10 = <String, SampleImage>{};
  String f11 = '';
  ExternalTag? f12;
  final f13 = <ExternalTag>[];
  reader.readMap((key) {
    switch (key) {
      case 'temperature':
        f0 = reader.readDouble();
      case 'nullableScore':
        if (reader.peekIsNull()) {
          reader.readNull();
          f1 = null;
        } else {
          f1 = reader.readDouble();
        }
      case 'delta':
        f2 = reader.readInt();
      case 'timestampFixed':
        f3 = reader.readInt();
      case 'negativeInt':
        f4 = reader.readInt();
      case 'nullableInt':
        if (reader.peekIsNull()) {
          reader.readNull();
          f5 = null;
        } else {
          f5 = reader.readInt();
        }
      case 'nullableBool':
        if (reader.peekIsNull()) {
          reader.readNull();
          f6 = null;
        } else {
          f6 = reader.readBool();
        }
      case 'payloadBytes':
        f7 = reader.readBytes();
      case 'optionalBytes':
        if (reader.peekIsNull()) {
          reader.readNull();
          f8 = null;
        } else {
          f8 = reader.readBytes();
        }
      case 'counters':
        reader.readTypedMap(() {
          final mapKey = reader.readString();
          f9[mapKey] = reader.readInt();
        });
      case 'namedImages':
        reader.readTypedMap(() {
          final mapKey = reader.readString();
          f10[mapKey] = _$SampleImageReadCbor(reader);
        });
      case 'custom_wire_name':
        f11 = reader.readString();
      case 'externalTag':
        f12 = ExternalTag.fromCbor(reader.readRawItemView());
      case 'tags':
        reader.readArray(
          () => f13.add(ExternalTag.fromCbor(reader.readRawItemView())),
        );
      default:
        reader.skip();
    }
  });
  return SampleRichMetrics(
    temperature: f0,
    nullableScore: f1,
    delta: f2,
    timestampFixed: f3,
    negativeInt: f4,
    nullableInt: f5,
    nullableBool: f6,
    payloadBytes: f7,
    optionalBytes: f8,
    counters: f9,
    namedImages: f10,
    customName: f11,
    externalTag:
        f12 ??
        (throw const FormatException('Missing required field "externalTag"')),
    tags: f13,
  );
}

Uint8List _$SampleRichMetricsToCbor(SampleRichMetrics instance) {
  final writer = CborWriter();
  _$SampleRichMetricsWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$SampleRichMetricsWriteCbor(
  CborWriter writer,
  SampleRichMetrics instance,
) {
  var count = 10;
  if (instance.nullableScore != null) count++;
  if (instance.nullableInt != null) count++;
  if (instance.nullableBool != null) count++;
  if (instance.optionalBytes != null) count++;
  writer.writeMapHeader(count);
  writer.writeString('temperature');
  writer.writeDouble(instance.temperature);
  final v1 = instance.nullableScore;
  if (v1 != null) {
    writer.writeString('nullableScore');
    writer.writeDouble(v1);
  }
  writer.writeString('delta');
  writer.writeInt(instance.delta);
  writer.writeString('timestampFixed');
  writer.writeInt(instance.timestampFixed);
  writer.writeString('negativeInt');
  writer.writeInt(instance.negativeInt);
  final v5 = instance.nullableInt;
  if (v5 != null) {
    writer.writeString('nullableInt');
    writer.writeInt(v5);
  }
  final v6 = instance.nullableBool;
  if (v6 != null) {
    writer.writeString('nullableBool');
    writer.writeBool(v6);
  }
  writer.writeString('payloadBytes');
  writer.writeBytes(instance.payloadBytes);
  final v8 = instance.optionalBytes;
  if (v8 != null) {
    writer.writeString('optionalBytes');
    writer.writeBytes(v8);
  }
  writer.writeString('counters');
  writer.writeMapHeader(instance.counters.length);
  for (final entry in instance.counters.entries) {
    writer.writeString(entry.key);
    writer.writeInt(entry.value);
  }
  writer.writeString('namedImages');
  writer.writeMapHeader(instance.namedImages.length);
  for (final entry in instance.namedImages.entries) {
    writer.writeString(entry.key);
    _$SampleImageWriteCbor(writer, entry.value);
  }
  writer.writeString('custom_wire_name');
  writer.writeString(instance.customName);
  writer.writeString('externalTag');
  writer.writeRawBytes(instance.externalTag.toCbor());
  writer.writeString('tags');
  writer.writeArrayHeader(instance.tags.length);
  for (final item in instance.tags) {
    writer.writeRawBytes(item.toCbor());
  }
}

SamplePagedResult<T> _$SamplePagedResultFromProtobuf<T>(
  Uint8List bytes,
  T Function(Uint8List) fromProtobufT,
) => _$SamplePagedResultReadProtobuf<T>(
  ProtobufReader(bytes),
  bytes.length,
  fromProtobufT,
);

SamplePagedResult<T> _$SamplePagedResultReadProtobuf<T>(
  ProtobufReader reader,
  int end,
  T Function(Uint8List) fromProtobufT,
) {
  final f0 = <T>[];
  int f1 = 0;
  int f2 = 0;
  int f3 = 0;
  int f4 = 0;
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0.add(fromProtobufT(reader.readBytesView()));
      case 2:
        f1 = reader.readVarint();
      case 3:
        f2 = reader.readVarint();
      case 4:
        f3 = reader.readVarint();
      case 5:
        f4 = reader.readVarint();
      default:
        reader.skip(wire);
    }
  }
  return SamplePagedResult(f0, f1, f2, f3, f4);
}

Uint8List _$SamplePagedResultToProtobuf<T>(
  SamplePagedResult<T> instance,
  Uint8List Function(T) toProtobufT,
) {
  final writer = ProtobufWriter();
  _$SamplePagedResultWriteProtobuf(writer, instance, toProtobufT);
  return writer.toBytes();
}

void _$SamplePagedResultWriteProtobuf<T>(
  ProtobufWriter writer,
  SamplePagedResult<T> instance,
  Uint8List Function(T) toProtobufT,
) {
  for (final item in instance.data) {
    writer.writeRawMessage(1, toProtobufT(item));
  }
  writer.writeInt(2, instance.page);
  writer.writeInt(3, instance.size);
  writer.writeInt(4, instance.totalPages);
  writer.writeInt(5, instance.totalElements);
}

SamplePagedResult<T> _$SamplePagedResultFromCbor<T>(
  Uint8List bytes,
  T Function(Uint8List) fromCborT,
) => _$SamplePagedResultReadCbor<T>(CborReader(bytes), fromCborT);

SamplePagedResult<T> _$SamplePagedResultReadCbor<T>(
  CborReader reader,
  T Function(Uint8List) fromCborT,
) {
  final f0 = <T>[];
  int f1 = 0;
  int f2 = 0;
  int f3 = 0;
  int f4 = 0;
  reader.readMap((key) {
    switch (key) {
      case 'data':
        reader.readArray(() => f0.add(fromCborT(reader.readRawItemView())));
      case 'page':
        f1 = reader.readInt();
      case 'size':
        f2 = reader.readInt();
      case 'totalPages':
        f3 = reader.readInt();
      case 'totalElements':
        f4 = reader.readInt();
      default:
        reader.skip();
    }
  });
  return SamplePagedResult(f0, f1, f2, f3, f4);
}

Uint8List _$SamplePagedResultToCbor<T>(
  SamplePagedResult<T> instance,
  Uint8List Function(T) toCborT,
) {
  final writer = CborWriter();
  _$SamplePagedResultWriteCbor(writer, instance, toCborT);
  return writer.toBytes();
}

void _$SamplePagedResultWriteCbor<T>(
  CborWriter writer,
  SamplePagedResult<T> instance,
  Uint8List Function(T) toCborT,
) {
  writer.writeMapHeader(5);
  writer.writeString('data');
  writer.writeArrayHeader(instance.data.length);
  for (final item in instance.data) {
    writer.writeRawBytes(toCborT(item));
  }
  writer.writeString('page');
  writer.writeInt(instance.page);
  writer.writeString('size');
  writer.writeInt(instance.size);
  writer.writeString('totalPages');
  writer.writeInt(instance.totalPages);
  writer.writeString('totalElements');
  writer.writeInt(instance.totalElements);
}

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
