import 'package:analyzer/dart/element/element.dart';
import 'package:binary_annotation/binary_annotation.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'cbor_code_emitter.dart';
import 'model_inspector.dart';
import 'protobuf_code_emitter.dart';

/// Generates direct single-pass Protobuf and CBOR decoders and encoders for
/// classes annotated with `@BinarySerializable`.
class BinarySerializableGenerator
    extends GeneratorForAnnotation<BinarySerializable> {
  static const ProtobufCodeEmitter _protoEmitter = ProtobufCodeEmitter();
  static const CborCodeEmitter _cborEmitter = CborCodeEmitter();

  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    if (element is! ClassElement) {
      throw InvalidGenerationSourceError(
        '@BinarySerializable can only be applied to classes.',
        element: element,
      );
    }

    final createProtobuf = annotation.read('createProtobuf').boolValue;
    final createToProtobuf = annotation.read('createToProtobuf').boolValue;
    final createCbor = annotation.read('createCbor').boolValue;
    final createToCbor = annotation.read('createToCbor').boolValue;
    final genericFactories = annotation
        .read('genericArgumentFactories')
        .boolValue;

    final fields = ModelInspector.inspectFields(element);
    final typeParams = genericFactories
        ? element.typeParameters.map((tp) => tp.displayName).toList()
        : const <String>[];
    final currentLibrary = element.library;
    final buffer = StringBuffer();

    if (createProtobuf) {
      _protoEmitter.emitDecoder(
        buffer,
        element,
        fields,
        typeParams,
        currentLibrary,
      );
      buffer.writeln();
    }
    if (createToProtobuf) {
      _protoEmitter.emitEncoder(
        buffer,
        element,
        fields,
        typeParams,
        currentLibrary,
      );
      buffer.writeln();
    }
    if (createCbor) {
      _cborEmitter.emitDecoder(
        buffer,
        element,
        fields,
        typeParams,
        currentLibrary,
      );
      buffer.writeln();
    }
    if (createToCbor) {
      _cborEmitter.emitEncoder(
        buffer,
        element,
        fields,
        typeParams,
        currentLibrary,
      );
      buffer.writeln();
    }

    return buffer.toString().trimRight();
  }
}
