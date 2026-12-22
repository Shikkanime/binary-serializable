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
  /// Describes a single field in a [ProtoSchema] with [name], [kind],
  /// [repeated], [nullable], [enumValues], and [message].
  const ProtoField(
    this.name,
    this.kind, {
    this.repeated = false,
    this.nullable = false,
    this.enumValues,
    this.message,
  });

  /// Field name matching the decoded map key.
  final String name;

  /// Protobuf wire kind carried by this field.
  final ProtoKind kind;

  /// Whether this field decodes into a list of values.
  final bool repeated;

  /// Whether omitted values default to `null`.
  final bool nullable;

  /// Ordered wire constant names when [kind] is [ProtoKind.enumeration].
  final List<String>? enumValues;

  /// Nested message schema when [kind] is [ProtoKind.message].
  final ProtoSchema? message;
}

/// Description of a protobuf message, indexed by field number.
class ProtoSchema {
  /// Creates a [ProtoSchema] indexed by wire field numbers in [fields].
  const ProtoSchema(this.fields);

  /// Mapping from Protobuf field number to its [ProtoField] description.
  final Map<int, ProtoField> fields;
}

/// Decodes [bytes] using [schema] into a `Map<String, dynamic>` suitable for
/// `json_serializable` `fromJson` factories.
///
/// Uses [ProtobufReader] internally (zero-copy slices, bounds-checked `skip`,
/// signed varints, `double`/`float`, `bytes`, and proper nullable defaults).
/// Prefer `@BinarySerializable()` generated decoders for maximum throughput.
Map<String, dynamic> decodeProtobuf(Uint8List bytes, ProtoSchema schema) =>
    _decodeProtobufRange(ProtobufReader(bytes), bytes.length, schema);

/// Decodes a message from [reader] up to [end] according to [schema].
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
      _decodePackedField(reader, values, field, wireType);
      continue;
    }
    _decodeField(reader, values, field, wireType);
  }

  return values;
}

/// Decodes a packed repeated [field] of [wireType] from [reader] into [values].
void _decodePackedField(
  ProtobufReader reader,
  Map<String, dynamic> values,
  ProtoField field,
  int wireType,
) {
  final packedEnd = reader.pushLimit();
  while (reader.offset < packedEnd) {
    _add(values, field, _readScalar(reader, field, wireType));
  }
}

/// Decodes one non-packed [field] of [wireType] from [reader] into [values].
void _decodeField(
  ProtobufReader reader,
  Map<String, dynamic> values,
  ProtoField field,
  int wireType,
) {
  switch (field.kind) {
    case ProtoKind.string:
      _readWithWire(reader, values, field, wireType, 2, reader.readString);
    case ProtoKind.bytes:
      _readWithWire(reader, values, field, wireType, 2, reader.readBytes);
    case ProtoKind.integer:
    case ProtoKind.boolean:
    case ProtoKind.enumeration:
      _readWithWire(
        reader,
        values,
        field,
        wireType,
        0,
        () => _readScalar(reader, field, wireType),
      );
    case ProtoKind.floating:
      _decodeFloatField(reader, values, field, wireType);
    case ProtoKind.message:
      _readWithWire(reader, values, field, wireType, 2, () {
        final nestedEnd = reader.pushLimit();
        return _decodeProtobufRange(reader, nestedEnd, field.message!);
      });
  }
}

/// Reads [field] from [reader] into [values] via [read] when [wireType] equals
/// [expectedWire]; otherwise skips it.
void _readWithWire(
  ProtobufReader reader,
  Map<String, dynamic> values,
  ProtoField field,
  int wireType,
  int expectedWire,
  Object? Function() read,
) {
  if (wireType != expectedWire) {
    reader.skip(wireType);
    return;
  }
  _add(values, field, read());
}

/// Decodes float32 or float64 [field] of [wireType] from [reader] into [values].
void _decodeFloatField(
  ProtobufReader reader,
  Map<String, dynamic> values,
  ProtoField field,
  int wireType,
) {
  if (wireType == 1) {
    _add(values, field, reader.readDouble());
  } else if (wireType == 5) {
    _add(values, field, reader.readFloat());
  } else {
    reader.skip(wireType);
  }
}

/// Returns whether [kind] supports Protobuf packed repeated encoding.
bool _isPackable(ProtoKind kind) =>
    kind == ProtoKind.integer ||
    kind == ProtoKind.boolean ||
    kind == ProtoKind.enumeration;

/// Returns the default decoded value for [field] when omitted on the wire.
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

/// Reads a scalar value for [field] with [wireType] from [reader].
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

/// Stores or appends decoded [value] for [field] inside [values].
void _add(Map<String, dynamic> values, ProtoField field, dynamic value) {
  if (field.repeated) {
    (values[field.name] as List<dynamic>).add(value);
  } else {
    values[field.name] = value;
  }
}
