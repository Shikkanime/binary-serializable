// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nested_external.dart';

// **************************************************************************
// BinarySerializableGenerator
// **************************************************************************

ExternalTag _$ExternalTagFromProtobuf(Uint8List bytes) =>
    _$ExternalTagReadProtobuf(ProtobufReader(bytes), bytes.length);

ExternalTag _$ExternalTagReadProtobuf(ProtobufReader reader, int end) {
  String f0 = '';
  String f1 = '';
  while (reader.offset < end) {
    final key = reader.readVarint();
    final wire = key & 7;
    switch (key >> 3) {
      case 1:
        f0 = reader.readString();
      case 2:
        f1 = reader.readString();
      default:
        reader.skip(wire);
    }
  }
  return ExternalTag(f0, f1);
}

Uint8List _$ExternalTagToProtobuf(ExternalTag instance) {
  final writer = ProtobufWriter();
  _$ExternalTagWriteProtobuf(writer, instance);
  return writer.toBytes();
}

void _$ExternalTagWriteProtobuf(ProtobufWriter writer, ExternalTag instance) {
  writer.writeString(1, instance.key);
  writer.writeString(2, instance.value);
}

ExternalTag _$ExternalTagFromCbor(Uint8List bytes) =>
    _$ExternalTagReadCbor(CborReader(bytes));

ExternalTag _$ExternalTagReadCbor(CborReader reader) {
  String f0 = '';
  String f1 = '';
  reader.readMap((key) {
    switch (key) {
      case 'key':
        f0 = reader.readString();
      case 'value':
        f1 = reader.readString();
      default:
        reader.skip();
    }
  });
  return ExternalTag(f0, f1);
}

Uint8List _$ExternalTagToCbor(ExternalTag instance) {
  final writer = CborWriter();
  _$ExternalTagWriteCbor(writer, instance);
  return writer.toBytes();
}

void _$ExternalTagWriteCbor(CborWriter writer, ExternalTag instance) {
  writer.writeMapHeader(2);
  writer.writeString('key');
  writer.writeString(instance.key);
  writer.writeString('value');
  writer.writeString(instance.value);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ExternalTag _$ExternalTagFromJson(Map<String, dynamic> json) =>
    ExternalTag(json['key'] as String, json['value'] as String);

Map<String, dynamic> _$ExternalTagToJson(ExternalTag instance) =>
    <String, dynamic>{'key': instance.key, 'value': instance.value};
