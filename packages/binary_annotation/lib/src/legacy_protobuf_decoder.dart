import 'dart:typed_data';

import 'protobuf_wire.dart';

/// Kind of value a legacy `ProtoSchema` field carries.
enum ProtoKind {
  string,
  integer,
  floating,
  boolean,
  bytes,
  enumeration,
  message,
}

/// Description of one field of a protobuf message for [decodeProtobuf].
class ProtoField {
  const ProtoField(
    this.name,
    this.kind, {
    this.repeated = false,
    this.nullable = false,
    this.enumValues,
    this.message,
  });

  final String name;
  final ProtoKind kind;
  final bool repeated;
  final bool nullable;
  final List<String>? enumValues;
  final ProtoSchema? message;
}

/// Description of a protobuf message, indexed by field number.
class ProtoSchema {
  const ProtoSchema(this.fields);

  final Map<int, ProtoField> fields;
}

/// Legacy schema-driven Protobuf decoder returning a `Map<String, dynamic>`
/// suitable for `json_serializable` `fromJson` factories.
///
/// Uses [ProtobufReader] internally (zero-copy slices, bounds-checked `skip`,
/// signed varints, `double`/`float`, `bytes`, and proper nullable defaults).
/// Prefer `@BinarySerializable()` generated decoders for maximum throughput.
Map<String, dynamic> decodeProtobuf(Uint8List bytes, ProtoSchema schema) =>
    _decodeProtobufRange(ProtobufReader(bytes), bytes.length, schema);

Map<String, dynamic> _decodeProtobufRange(
  ProtobufReader reader,
  int end,
  ProtoSchema schema,
) {
  final values = <String, dynamic>{
    for (final field in schema.fields.values) field.name: _defaultValue(field),
  };

  while (reader.offset < end) {
    final key = reader.readVarint();
    final number = key >> 3;
    final wireType = key & 7;
    final field = schema.fields[number];

    if (field == null) {
      reader.skip(wireType);
      continue;
    }

    if (wireType == 2 && field.repeated && _isPackable(field.kind)) {
      final packedEnd = reader.pushLimit();
      while (reader.offset < packedEnd) {
        _add(values, field, _readScalar(reader, field, wireType));
      }
      continue;
    }

    switch (field.kind) {
      case ProtoKind.string:
        if (wireType != 2) {
          reader.skip(wireType);
        } else {
          _add(values, field, reader.readString());
        }
      case ProtoKind.bytes:
        if (wireType != 2) {
          reader.skip(wireType);
        } else {
          _add(values, field, reader.readBytes());
        }
      case ProtoKind.integer:
      case ProtoKind.boolean:
      case ProtoKind.enumeration:
        if (wireType != 0) {
          reader.skip(wireType);
        } else {
          _add(values, field, _readScalar(reader, field, wireType));
        }
      case ProtoKind.floating:
        if (wireType == 1) {
          _add(values, field, reader.readDouble());
        } else if (wireType == 5) {
          _add(values, field, reader.readFloat());
        } else {
          reader.skip(wireType);
        }
      case ProtoKind.message:
        if (wireType != 2) {
          reader.skip(wireType);
        } else {
          final nestedEnd = reader.pushLimit();
          _add(
            values,
            field,
            _decodeProtobufRange(reader, nestedEnd, field.message!),
          );
        }
    }
  }

  return values;
}

bool _isPackable(ProtoKind kind) =>
    kind == ProtoKind.integer ||
    kind == ProtoKind.boolean ||
    kind == ProtoKind.enumeration;

dynamic _defaultValue(ProtoField field) {
  if (field.repeated) return <dynamic>[];
  if (field.nullable) return null;

  return switch (field.kind) {
    ProtoKind.string => '',
    ProtoKind.integer => 0,
    ProtoKind.floating => 0.0,
    ProtoKind.boolean => false,
    ProtoKind.bytes => Uint8List(0),
    ProtoKind.enumeration => field.enumValues!.first,
    ProtoKind.message => null,
  };
}

dynamic _readScalar(ProtobufReader reader, ProtoField field, int wireType) {
  final value = reader.readVarint();

  return switch (field.kind) {
    ProtoKind.integer => value,
    ProtoKind.boolean => value != 0,
    ProtoKind.enumeration =>
      value >= 0 && value < field.enumValues!.length
          ? field.enumValues![value]
          : '$value',
    _ => value,
  };
}

void _add(Map<String, dynamic> values, ProtoField field, dynamic value) {
  if (field.repeated) {
    (values[field.name] as List<dynamic>).add(value);
  } else {
    values[field.name] = value;
  }
}
