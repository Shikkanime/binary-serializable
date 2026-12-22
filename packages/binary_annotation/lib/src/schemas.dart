import 'legacy_protobuf_decoder.dart';

/// Creates a page envelope schema wrapping [element], mirroring `PageDto<T>`.
ProtoSchema pageSchema(ProtoSchema element) => ProtoSchema({
  1: ProtoField('data', ProtoKind.message, repeated: true, message: element),
  2: ProtoField('page', ProtoKind.integer),
  3: ProtoField('size', ProtoKind.integer),
  4: ProtoField('totalPages', ProtoKind.integer),
  5: ProtoField('totalElements', ProtoKind.integer),
});
