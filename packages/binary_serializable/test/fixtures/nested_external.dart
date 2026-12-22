import 'dart:typed_data';

import 'package:binary_annotation/binary_annotation.dart';
import 'package:json_annotation/json_annotation.dart';

part 'nested_external.g.dart';

@BinarySerializable()
@JsonSerializable()
class ExternalTag {
  final String key;
  final String value;

  const ExternalTag(this.key, this.value);

  factory ExternalTag.fromJson(Map<String, dynamic> json) =>
      _$ExternalTagFromJson(json);
  Map<String, dynamic> toJson() => _$ExternalTagToJson(this);

  factory ExternalTag.fromProtobuf(Uint8List bytes) =>
      _$ExternalTagFromProtobuf(bytes);
  Uint8List toProtobuf() => _$ExternalTagToProtobuf(this);

  factory ExternalTag.fromCbor(Uint8List bytes) => _$ExternalTagFromCbor(bytes);
  Uint8List toCbor() => _$ExternalTagToCbor(this);
}
