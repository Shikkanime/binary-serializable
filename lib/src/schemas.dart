import 'protobuf_decoder.dart';

/// Page envelope shared by paged endpoints mirroring `PageDto<T>`.
///
/// The four pagination fields are written once; an endpoint only declares the schema of its rows.
ProtoSchema pageSchema(ProtoSchema element) => ProtoSchema({
  1: ProtoField('data', ProtoKind.message, repeated: true, message: element),
  2: ProtoField('page', ProtoKind.integer),
  3: ProtoField('size', ProtoKind.integer),
  4: ProtoField('totalPages', ProtoKind.integer),
  5: ProtoField('totalElements', ProtoKind.integer),
});
