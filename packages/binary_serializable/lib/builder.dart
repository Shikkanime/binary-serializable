import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'src/binary_serializable_generator.dart';
import 'src/proto_schema_generator.dart';

/// Generates direct single-pass Protobuf and CBOR decoders and encoders
/// (`_$ModelFromProtobuf`, `_$ModelToProtobuf`, `_$ModelFromCbor`, `_$ModelToCbor`)
/// into the shared `*.g.dart` part file using [options].
Builder binarySerializableBuilder(BuilderOptions options) =>
    SharedPartBuilder([BinarySerializableGenerator()], 'binary_serializable');

/// Legacy builder generating one `<model>.proto.dart` schema library per
/// `@ProtoMessage` model using [options].
Builder protoSchemaBuilder(BuilderOptions options) =>
    LibraryBuilder(ProtoSchemaGenerator(), generatedExtension: '.proto.dart');
