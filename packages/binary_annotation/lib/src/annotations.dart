/// Generates direct single-pass Protobuf and/or CBOR decoders and encoders
/// for a Dart class mirroring `kotlinx.serialization`.
class BinarySerializable {
  /// Creates a [BinarySerializable] annotation with [createProtobuf],
  /// [createToProtobuf], [createCbor], [createToCbor], and
  /// [genericArgumentFactories].
  const BinarySerializable({
    this.createProtobuf = true,
    this.createToProtobuf = true,
    this.createCbor = true,
    this.createToCbor = true,
    this.genericArgumentFactories = false,
  });

  /// Whether to generate the Protobuf decoder helper.
  final bool createProtobuf;

  /// Whether to generate the Protobuf encoder helper.
  final bool createToProtobuf;

  /// Whether to generate the CBOR decoder helper.
  final bool createCbor;

  /// Whether to generate the CBOR encoder helper.
  final bool createToCbor;

  /// Whether to accept generic type-argument factory callbacks.
  final bool genericArgumentFactories;
}

/// Optional per-field overrides for binary serialization.
class BinaryField {
  /// Creates a [BinaryField] override annotation with optional [number] and
  /// [name].
  const BinaryField({this.number, this.name});

  /// Explicit Protobuf field number matching the Kotlin DTO declaration order.
  final int? number;

  /// Explicit CBOR / map key name when it differs from the Dart field name.
  final String? name;
}

/// Encodes an `int` field using Protobuf ZigZag varint (`sint32` / `sint64`).
class ProtoSigned {
  /// Creates a [ProtoSigned] annotation.
  const ProtoSigned();
}

/// Encodes an `int` field using Protobuf fixed 64-bit little-endian wire format (`fixed64`).
class ProtoFixed {
  /// Creates a [ProtoFixed] annotation.
  const ProtoFixed();
}

/// Legacy marker annotation for `protoSchemaBuilder` emitting `<model>.proto.dart`.
///
/// Prefer [BinarySerializable] for direct single-pass zero-copy decoders and encoders.
class ProtoMessage {
  /// Creates a [ProtoMessage] annotation.
  const ProtoMessage();
}

/// Assigns the Protobuf field number of a model field explicitly.
///
/// When used on a class, annotate **every** serialized field with `@ProtoNumber(n)`.
class ProtoNumber {
  /// Creates a [ProtoNumber] annotation with explicit wire [number].
  const ProtoNumber(this.number);

  /// Wire field number assigned to the annotated field.
  final int number;
}

/// Ranks a constant of a Dart enum mirroring a Kotlin enum on the Protobuf wire.
///
/// When used on an enum, annotate **every** wire constant with `@ProtoOrder(n)`.
/// The client-side `unknown` fallback is never annotated nor listed.
class ProtoOrder {
  /// Creates a [ProtoOrder] annotation with explicit wire [order].
  const ProtoOrder(this.order);

  /// Wire ordinal rank assigned to the annotated enum constant.
  final int order;
}
