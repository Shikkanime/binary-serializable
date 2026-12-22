import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:binary_annotation/binary_annotation.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'model_inspector.dart';

/// Generates direct single-pass Protobuf and CBOR decoders and encoders for
/// classes annotated with `@BinarySerializable`.
class BinarySerializableGenerator
    extends GeneratorForAnnotation<BinarySerializable> {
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
      _emitProtobufDecoder(buffer, element, fields, typeParams, currentLibrary);
      buffer.writeln();
    }
    if (createToProtobuf) {
      _emitProtobufEncoder(buffer, element, fields, typeParams, currentLibrary);
      buffer.writeln();
    }
    if (createCbor) {
      _emitCborDecoder(buffer, element, fields, typeParams, currentLibrary);
      buffer.writeln();
    }
    if (createToCbor) {
      _emitCborEncoder(buffer, element, fields, typeParams, currentLibrary);
      buffer.writeln();
    }

    return buffer.toString().trimRight();
  }

  // ---------------------------------------------------------------------------
  // Protobuf decoder
  // ---------------------------------------------------------------------------

  /// Emits Protobuf decoder helpers for [model] and [fields] into [out],
  /// passing [typeParams] and resolving nested types against [currentLibrary].
  void _emitProtobufDecoder(
    StringBuffer out,
    ClassElement model,
    List<FieldSpec> fields,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final name = model.displayName;
    final tDecl = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final tArgs = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final factoryParams = typeParams
        .map((tp) => ', $tp Function(Uint8List) fromProtobuf$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', fromProtobuf$tp').join();

    // Public-facing entry point taking Uint8List.
    out.writeln(
      '$name$tArgs _\$${name}FromProtobuf$tDecl(Uint8List bytes$factoryParams) => '
      '_\$${name}ReadProtobuf$tArgs(ProtobufReader(bytes), bytes.length$factoryCallArgs);',
    );
    out.writeln();

    // Internal range-based reader allowing zero-copy nested message decoding.
    out.writeln(
      '$name$tArgs _\$${name}ReadProtobuf$tDecl('
      'ProtobufReader reader, int end$factoryParams) {',
    );

    final varNames = <String, String>{};
    final requiredNestedFields = <String>{};
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      final v = 'f$i';
      varNames[f.name] = v;
      final typeStr = _typeString(f.type);
      if (f.nullable) {
        out.writeln('  $typeStr $v;');
      } else if (_isList(f.type)) {
        final elemType = (f.type as InterfaceType).typeArguments.single;
        out.writeln('  final $v = <${_typeString(elemType)}>[];');
      } else if (_isMap(f.type)) {
        final args = (f.type as InterfaceType).typeArguments;
        out.writeln(
          '  final $v = <${_typeString(args[0])}, ${_typeString(args[1])}>{};',
        );
      } else if (ModelInspector.isBinarySerializable(f.type)) {
        requiredNestedFields.add(f.name);
        out.writeln('  $typeStr? $v;');
      } else {
        out.writeln('  $typeStr $v = ${_defaultExpr(f.type, typeParams)};');
      }
    }

    out.writeln('  while (reader.offset < end) {');
    out.writeln('    final key = reader.readVarint();');
    out.writeln('    final wire = key & 7;');
    out.writeln('    switch (key >> 3) {');

    for (final f in fields) {
      out.writeln('      case ${f.number}:');
      _emitProtoReadCase(out, f, varNames[f.name]!, typeParams, currentLibrary);
    }

    out.writeln('      default:');
    out.writeln('        reader.skip(wire);');
    out.writeln('    }');
    out.writeln('  }');
    out.writeln(
      '  return ${_constructorCall(model, varNames, requiredNestedFields)};',
    );
    out.writeln('}');
  }

  /// Emits one Protobuf switch case reading [field] into [target] inside [out],
  /// honoring [typeParams] and [currentLibrary].
  void _emitProtoReadCase(
    StringBuffer out,
    FieldSpec field,
    String target,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final type = field.type;
    if (_isList(type)) {
      final elem = (type as InterfaceType).typeArguments.single;
      if (_isProtoPackable(elem)) {
        out.writeln('        if (wire == 2) {');
        out.writeln('          final packedEnd = reader.pushLimit();');
        out.writeln('          while (reader.offset < packedEnd) {');
        out.writeln(
          '            $target.add(${_protoReadValueExpr(elem, field.intMode, typeParams, currentLibrary, null)});',
        );
        out.writeln('          }');
        out.writeln('        } else {');
        out.writeln(
          '          $target.add(${_protoReadValueExpr(elem, field.intMode, typeParams, currentLibrary, null)});',
        );
        out.writeln('        }');
      } else {
        out.writeln(
          '        $target.add(${_protoReadValueExpr(elem, field.intMode, typeParams, currentLibrary, null)});',
        );
      }
      return;
    }

    if (_isMap(type)) {
      final args = (type as InterfaceType).typeArguments;
      final kType = args[0];
      final vType = args[1];
      final kDefault = _defaultExpr(kType, typeParams);
      final vIsNested =
          ModelInspector.isBinarySerializable(vType) &&
          vType.nullabilitySuffix != NullabilitySuffix.question;
      out.writeln('        final mEnd = reader.pushLimit();');
      out.writeln('        var mapKey = $kDefault;');
      if (vIsNested) {
        out.writeln('        ${_typeString(vType)}? mapVal;');
      } else {
        final vDefault = _defaultExpr(vType, typeParams);
        out.writeln('        var mapVal = $vDefault;');
      }
      out.writeln('        while (reader.offset < mEnd) {');
      out.writeln('          final mk = reader.readVarint();');
      out.writeln('          switch (mk >> 3) {');
      out.writeln(
        '            case 1: mapKey = ${_protoReadValueExpr(kType, IntWireMode.varint, typeParams, currentLibrary, null)};',
      );
      out.writeln(
        '            case 2: mapVal = ${_protoReadValueExpr(vType, IntWireMode.varint, typeParams, currentLibrary, null)};',
      );
      out.writeln('            default: reader.skip(mk & 7);');
      out.writeln('          }');
      out.writeln('        }');
      if (vIsNested) {
        out.writeln('        if (mapVal != null) $target[mapKey] = mapVal;');
      } else {
        out.writeln('        $target[mapKey] = mapVal;');
      }
      return;
    }

    if (ModelInspector.isCoreType(type, 'double')) {
      out.writeln(
        '        $target = wire == 5 ? reader.readFloat() : reader.readDouble();',
      );
      return;
    }

    out.writeln(
      '        $target = ${_protoReadValueExpr(type, field.intMode, typeParams, currentLibrary, "wire")};',
    );
  }

  /// Builds a Dart expression reading [type] with [intMode], [typeParams],
  /// [currentLibrary], and optional [wireVar] from `reader`.
  String _protoReadValueExpr(
    DartType type,
    IntWireMode intMode,
    List<String> typeParams,
    LibraryElement currentLibrary,
    String? wireVar,
  ) {
    if (type is TypeParameterType && typeParams.contains(type.element.name)) {
      return 'fromProtobuf${type.element.name}(reader.readBytesView())';
    }
    final scalar = _protoScalarReadExpr(type, intMode, wireVar);
    if (scalar != null) return scalar;
    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) return _protoEnumDecodeExpr(enumSpec);
    if (ModelInspector.isBinarySerializable(type)) {
      final cls = (type as InterfaceType).element as ClassElement;
      if (cls.library == currentLibrary) {
        return '_\$${cls.displayName}ReadProtobuf(reader, reader.pushLimit())';
      }
      return '${cls.displayName}.fromProtobuf(reader.readBytesView())';
    }
    throw StateError(
      'Unsupported Protobuf field type: ${type.getDisplayString()}',
    );
  }

  /// Builds a read expression for scalar [type] using [intMode] and [wireVar].
  String? _protoScalarReadExpr(
    DartType type,
    IntWireMode intMode,
    String? wireVar,
  ) {
    if (ModelInspector.isCoreType(type, 'String')) return 'reader.readString()';
    if (ModelInspector.isCoreType(type, 'DateTime')) {
      return 'reader.readDateTime()';
    }
    if (ModelInspector.isCoreType(type, 'bool')) return 'reader.readBool()';
    if (ModelInspector.isCoreType(type, 'int')) {
      return switch (intMode) {
        IntWireMode.varint => 'reader.readVarint()',
        IntWireMode.signedZigZag => 'reader.readZigZagInt()',
        IntWireMode.fixed64 => 'reader.readFixed64()',
      };
    }
    if (ModelInspector.isCoreType(type, 'double')) {
      return wireVar != null
          ? '($wireVar == 5 ? reader.readFloat() : reader.readDouble())'
          : 'reader.readDouble()';
    }
    if (ModelInspector.isUint8List(type)) return 'reader.readBytes()';
    return null;
  }

  /// Builds a switch expression decoding enum [spec] from a varint.
  String _protoEnumDecodeExpr(EnumSpec spec) {
    final fallback = spec.hasUnknown
        ? '${spec.name}.unknown'
        : '${spec.name}.${spec.wireConstants.first}';
    final cases = [
      for (var i = 0; i < spec.wireConstants.length; i++)
        '$i => ${spec.name}.${spec.wireConstants[i]}',
      '_ => $fallback',
    ].join(', ');
    return 'switch (reader.readVarint()) { $cases }';
  }

  // ---------------------------------------------------------------------------
  // Protobuf encoder
  // ---------------------------------------------------------------------------

  /// Emits Protobuf encoder helpers for [model] and [fields] into [out],
  /// honoring [typeParams] and [currentLibrary].
  void _emitProtobufEncoder(
    StringBuffer out,
    ClassElement model,
    List<FieldSpec> fields,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final name = model.displayName;
    final tDecl = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final tArgs = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final factoryParams = typeParams
        .map((tp) => ', Uint8List Function($tp) toProtobuf$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', toProtobuf$tp').join();

    out.writeln(
      'Uint8List _\$${name}ToProtobuf$tDecl($name$tArgs instance$factoryParams) {',
    );
    out.writeln('  final writer = ProtobufWriter();');
    out.writeln('  _\$${name}WriteProtobuf(writer, instance$factoryCallArgs);');
    out.writeln('  return writer.toBytes();');
    out.writeln('}');
    out.writeln();

    out.writeln(
      'void _\$${name}WriteProtobuf$tDecl('
      'ProtobufWriter writer, $name$tArgs instance$factoryParams) {',
    );
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      final accessor = 'instance.${f.name}';
      final varName = f.nullable ? 'v$i' : accessor;
      if (f.nullable) {
        out.writeln('  final $varName = $accessor;');
        out.writeln('  if ($varName != null) {');
        _emitProtoWriteField(
          out,
          f,
          varName,
          typeParams,
          currentLibrary,
          indent: '    ',
        );
        out.writeln('  }');
      } else {
        _emitProtoWriteField(
          out,
          f,
          varName,
          typeParams,
          currentLibrary,
          indent: '  ',
        );
      }
    }
    out.writeln('}');
  }

  /// Emits statements writing [field] from [valueExpr] into [out] at [indent],
  /// honoring [typeParams] and [currentLibrary].
  void _emitProtoWriteField(
    StringBuffer out,
    FieldSpec field,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary, {
    required String indent,
  }) {
    final type = field.type;
    if (_isList(type)) {
      final elem = (type as InterfaceType).typeArguments.single;
      out.writeln('${indent}for (final item in $valueExpr) {');
      _emitProtoWriteSingle(
        out,
        field.number,
        elem,
        field.intMode,
        'item',
        typeParams,
        currentLibrary,
        indent: '$indent  ',
      );
      out.writeln('$indent}');
      return;
    }

    if (_isMap(type)) {
      final args = (type as InterfaceType).typeArguments;
      out.writeln('${indent}for (final entry in $valueExpr.entries) {');
      out.writeln('$indent  writer.writeNested(${field.number}, (nested) {');
      _emitProtoWriteSingle(
        out,
        1,
        args[0],
        IntWireMode.varint,
        'entry.key',
        typeParams,
        currentLibrary,
        writerVar: 'nested',
        indent: '$indent    ',
      );
      _emitProtoWriteSingle(
        out,
        2,
        args[1],
        IntWireMode.varint,
        'entry.value',
        typeParams,
        currentLibrary,
        writerVar: 'nested',
        indent: '$indent    ',
      );
      out.writeln('$indent  });');
      out.writeln('$indent}');
      return;
    }

    _emitProtoWriteSingle(
      out,
      field.number,
      type,
      field.intMode,
      valueExpr,
      typeParams,
      currentLibrary,
      indent: indent,
    );
  }

  /// Emits statements writing a single [type] value at [fieldNumber] from
  /// [valueExpr] into [out] using [intMode], [typeParams], [currentLibrary],
  /// [writerVar], and [indent].
  void _emitProtoWriteSingle(
    StringBuffer out,
    int fieldNumber,
    DartType type,
    IntWireMode intMode,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary, {
    String writerVar = 'writer',
    required String indent,
  }) {
    if (type is TypeParameterType && typeParams.contains(type.element.name)) {
      out.writeln(
        '$indent$writerVar.writeRawMessage($fieldNumber, toProtobuf${type.element.name}($valueExpr));',
      );
      return;
    }
    if (ModelInspector.isCoreType(type, 'String')) {
      out.writeln('$indent$writerVar.writeString($fieldNumber, $valueExpr);');
      return;
    }
    if (ModelInspector.isCoreType(type, 'DateTime')) {
      out.writeln('$indent$writerVar.writeDateTime($fieldNumber, $valueExpr);');
      return;
    }
    if (ModelInspector.isCoreType(type, 'bool')) {
      out.writeln('$indent$writerVar.writeBool($fieldNumber, $valueExpr);');
      return;
    }
    if (ModelInspector.isCoreType(type, 'int')) {
      final method = switch (intMode) {
        IntWireMode.varint => 'writeInt',
        IntWireMode.signedZigZag => 'writeSignedInt',
        IntWireMode.fixed64 => 'writeFixedInt',
      };
      out.writeln('$indent$writerVar.$method($fieldNumber, $valueExpr);');
      return;
    }
    if (ModelInspector.isCoreType(type, 'double')) {
      out.writeln('$indent$writerVar.writeDouble($fieldNumber, $valueExpr);');
      return;
    }
    if (ModelInspector.isUint8List(type)) {
      out.writeln('$indent$writerVar.writeBytes($fieldNumber, $valueExpr);');
      return;
    }
    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) {
      out.writeln(
        '$indent$writerVar.writeInt($fieldNumber, ${_protoEnumEncodeExpr(enumSpec, valueExpr)});',
      );
      return;
    }
    if (ModelInspector.isBinarySerializable(type)) {
      final cls = (type as InterfaceType).element as ClassElement;
      if (cls.library == currentLibrary) {
        out.writeln(
          '$indent$writerVar.writeNested($fieldNumber, (nested) => '
          '_\$${cls.displayName}WriteProtobuf(nested, $valueExpr));',
        );
      } else {
        out.writeln(
          '$indent$writerVar.writeRawMessage($fieldNumber, $valueExpr.toProtobuf());',
        );
      }
      return;
    }
    throw StateError(
      'Unsupported Protobuf field type: ${type.getDisplayString()}',
    );
  }

  /// Builds a switch expression encoding enum [spec] from [valueExpr].
  String _protoEnumEncodeExpr(EnumSpec spec, String valueExpr) {
    final cases = [
      for (var i = 0; i < spec.wireConstants.length; i++)
        '${spec.name}.${spec.wireConstants[i]} => $i',
      if (spec.hasUnknown) '${spec.name}.unknown => 0',
    ].join(', ');
    return 'switch ($valueExpr) { $cases }';
  }

  // ---------------------------------------------------------------------------
  // CBOR decoder
  // ---------------------------------------------------------------------------

  /// Emits CBOR decoder helpers for [model] and [fields] into [out], honoring
  /// [typeParams] and [currentLibrary].
  void _emitCborDecoder(
    StringBuffer out,
    ClassElement model,
    List<FieldSpec> fields,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final name = model.displayName;
    final tDecl = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final tArgs = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final factoryParams = typeParams
        .map((tp) => ', $tp Function(Uint8List) fromCbor$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', fromCbor$tp').join();

    out.writeln(
      '$name$tArgs _\$${name}FromCbor$tDecl(Uint8List bytes$factoryParams) => '
      '_\$${name}ReadCbor$tArgs(CborReader(bytes)$factoryCallArgs);',
    );
    out.writeln();

    out.writeln(
      '$name$tArgs _\$${name}ReadCbor$tDecl(CborReader reader$factoryParams) {',
    );

    final varNames = <String, String>{};
    final requiredNestedFields = <String>{};
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      final v = 'f$i';
      varNames[f.name] = v;
      final typeStr = _typeString(f.type);
      if (f.nullable) {
        out.writeln('  $typeStr $v;');
      } else if (_isList(f.type)) {
        final elemType = (f.type as InterfaceType).typeArguments.single;
        out.writeln('  final $v = <${_typeString(elemType)}>[];');
      } else if (_isMap(f.type)) {
        final args = (f.type as InterfaceType).typeArguments;
        out.writeln(
          '  final $v = <${_typeString(args[0])}, ${_typeString(args[1])}>{};',
        );
      } else if (ModelInspector.isBinarySerializable(f.type)) {
        requiredNestedFields.add(f.name);
        out.writeln('  $typeStr? $v;');
      } else {
        out.writeln('  $typeStr $v = ${_defaultExpr(f.type, typeParams)};');
      }
    }

    out.writeln('  reader.readMap((key) {');
    out.writeln('    switch (key) {');
    for (final f in fields) {
      out.writeln('      case ${ModelInspector.quote(f.wireName)}:');
      _emitCborReadCase(out, f, varNames[f.name]!, typeParams, currentLibrary);
    }
    out.writeln('      default:');
    out.writeln('        reader.skip();');
    out.writeln('    }');
    out.writeln('  });');
    out.writeln(
      '  return ${_constructorCall(model, varNames, requiredNestedFields)};',
    );
    out.writeln('}');
  }

  /// Emits one CBOR switch case reading [field] into [target] inside [out],
  /// honoring [typeParams] and [currentLibrary].
  void _emitCborReadCase(
    StringBuffer out,
    FieldSpec field,
    String target,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final type = field.type;
    if (field.nullable) {
      out.writeln('        if (reader.peekIsNull()) {');
      out.writeln('          reader.readNull();');
      out.writeln('          $target = null;');
      out.writeln('        } else {');
      if (_isList(type)) {
        final elem = (type as InterfaceType).typeArguments.single;
        out.writeln('          final list = <${_typeString(elem)}>[];');
        out.writeln(
          '          reader.readArray(() => list.add(${_cborReadValueExpr(elem, typeParams, currentLibrary)}));',
        );
        out.writeln('          $target = list;');
      } else if (_isMap(type)) {
        final args = (type as InterfaceType).typeArguments;
        out.writeln(
          '          final map = <${_typeString(args[0])}, ${_typeString(args[1])}>{};',
        );
        out.writeln('          reader.readTypedMap(() {');
        out.writeln(
          '            final mapKey = ${_cborReadValueExpr(args[0], typeParams, currentLibrary)};',
        );
        out.writeln(
          '            map[mapKey] = ${_cborReadValueExpr(args[1], typeParams, currentLibrary)};',
        );
        out.writeln('          });');
        out.writeln('          $target = map;');
      } else {
        out.writeln(
          '          $target = ${_cborReadValueExpr(type, typeParams, currentLibrary)};',
        );
      }
      out.writeln('        }');
      return;
    }

    if (_isList(type)) {
      final elem = (type as InterfaceType).typeArguments.single;
      out.writeln(
        '        reader.readArray(() => $target.add(${_cborReadValueExpr(elem, typeParams, currentLibrary)}));',
      );
      return;
    }

    if (_isMap(type)) {
      final args = (type as InterfaceType).typeArguments;
      out.writeln('        reader.readTypedMap(() {');
      out.writeln(
        '          final mapKey = ${_cborReadValueExpr(args[0], typeParams, currentLibrary)};',
      );
      out.writeln(
        '          $target[mapKey] = ${_cborReadValueExpr(args[1], typeParams, currentLibrary)};',
      );
      out.writeln('        });');
      return;
    }

    out.writeln(
      '        $target = ${_cborReadValueExpr(type, typeParams, currentLibrary)};',
    );
  }

  /// Builds a Dart expression reading CBOR [type] with [typeParams] and
  /// [currentLibrary].
  String _cborReadValueExpr(
    DartType type,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    if (type is TypeParameterType && typeParams.contains(type.element.name)) {
      return 'fromCbor${type.element.name}(reader.readRawItemView())';
    }
    final scalar = _cborScalarReadExpr(type);
    if (scalar != null) return scalar;
    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) return _cborEnumDecodeExpr(enumSpec);
    if (ModelInspector.isBinarySerializable(type)) {
      final cls = (type as InterfaceType).element as ClassElement;
      if (cls.library == currentLibrary) {
        return '_\$${cls.displayName}ReadCbor(reader)';
      }
      return '${cls.displayName}.fromCbor(reader.readRawItemView())';
    }
    throw StateError('Unsupported CBOR field type: ${type.getDisplayString()}');
  }

  /// Builds a CBOR read expression for scalar [type], or `null`.
  String? _cborScalarReadExpr(DartType type) {
    if (ModelInspector.isCoreType(type, 'String')) return 'reader.readString()';
    if (ModelInspector.isCoreType(type, 'DateTime')) {
      return 'reader.readDateTime()';
    }
    if (ModelInspector.isCoreType(type, 'int')) return 'reader.readInt()';
    if (ModelInspector.isCoreType(type, 'double')) return 'reader.readDouble()';
    if (ModelInspector.isCoreType(type, 'bool')) return 'reader.readBool()';
    if (ModelInspector.isUint8List(type)) return 'reader.readBytes()';
    return null;
  }

  /// Builds a switch expression decoding enum [spec] from a CBOR string.
  String _cborEnumDecodeExpr(EnumSpec spec) {
    final fallback = spec.hasUnknown
        ? '${spec.name}.unknown'
        : '${spec.name}.${spec.wireConstants.first}';
    final cases = [
      for (final c in spec.wireConstants)
        '${ModelInspector.quote(c)} => ${spec.name}.$c',
      '_ => $fallback',
    ].join(', ');
    return 'switch (reader.readString()) { $cases }';
  }

  // ---------------------------------------------------------------------------
  // CBOR encoder
  // ---------------------------------------------------------------------------

  /// Emits CBOR encoder helpers for [model] and [fields] into [out], honoring
  /// [typeParams] and [currentLibrary].
  void _emitCborEncoder(
    StringBuffer out,
    ClassElement model,
    List<FieldSpec> fields,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final name = model.displayName;
    final tDecl = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final tArgs = typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';
    final factoryParams = typeParams
        .map((tp) => ', Uint8List Function($tp) toCbor$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', toCbor$tp').join();

    out.writeln(
      'Uint8List _\$${name}ToCbor$tDecl($name$tArgs instance$factoryParams) {',
    );
    out.writeln('  final writer = CborWriter();');
    out.writeln('  _\$${name}WriteCbor(writer, instance$factoryCallArgs);');
    out.writeln('  return writer.toBytes();');
    out.writeln('}');
    out.writeln();

    out.writeln(
      'void _\$${name}WriteCbor$tDecl('
      'CborWriter writer, $name$tArgs instance$factoryParams) {',
    );

    final nonNullableCount = fields.where((f) => !f.nullable).length;
    final nullableFields = fields.where((f) => f.nullable).toList();
    if (nullableFields.isEmpty) {
      out.writeln('  writer.writeMapHeader($nonNullableCount);');
    } else {
      out.writeln('  var count = $nonNullableCount;');
      for (final f in nullableFields) {
        out.writeln('  if (instance.${f.name} != null) count++;');
      }
      out.writeln('  writer.writeMapHeader(count);');
    }

    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      final accessor = 'instance.${f.name}';
      final varName = f.nullable ? 'v$i' : accessor;
      if (f.nullable) {
        out.writeln('  final $varName = $accessor;');
        out.writeln('  if ($varName != null) {');
        out.writeln(
          '    writer.writeString(${ModelInspector.quote(f.wireName)});',
        );
        _emitCborWriteValue(
          out,
          f.type,
          varName,
          typeParams,
          currentLibrary,
          indent: '    ',
        );
        out.writeln('  }');
      } else {
        out.writeln(
          '  writer.writeString(${ModelInspector.quote(f.wireName)});',
        );
        _emitCborWriteValue(
          out,
          f.type,
          varName,
          typeParams,
          currentLibrary,
          indent: '  ',
        );
      }
    }
    out.writeln('}');
  }

  /// Emits CBOR write statements for [type] and [valueExpr] into [out] at
  /// [indent], honoring [typeParams] and [currentLibrary].
  void _emitCborWriteValue(
    StringBuffer out,
    DartType type,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary, {
    required String indent,
  }) {
    if (_isList(type)) {
      final elem = (type as InterfaceType).typeArguments.single;
      _emitCborWriteList(
        out,
        elem,
        valueExpr,
        typeParams,
        currentLibrary,
        indent,
      );
      return;
    }
    if (_isMap(type)) {
      final args = (type as InterfaceType).typeArguments;
      _emitCborWriteMap(
        out,
        args[0],
        args[1],
        valueExpr,
        typeParams,
        currentLibrary,
        indent,
      );
      return;
    }
    final scalar = _cborScalarWriteStmt(type, valueExpr, typeParams);
    if (scalar != null) {
      out.writeln('$indent$scalar');
      return;
    }
    if (ModelInspector.isBinarySerializable(type)) {
      final cls = (type as InterfaceType).element as ClassElement;
      if (cls.library == currentLibrary) {
        out.writeln(
          '${indent}_\$${cls.displayName}WriteCbor(writer, $valueExpr);',
        );
      } else {
        out.writeln('${indent}writer.writeRawBytes($valueExpr.toCbor());');
      }
      return;
    }
    throw StateError('Unsupported CBOR field type: ${type.getDisplayString()}');
  }

  /// Emits CBOR array encoding for [elem] items from [valueExpr] into [out]
  /// at [indent], honoring [typeParams] and [currentLibrary].
  void _emitCborWriteList(
    StringBuffer out,
    DartType elem,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary,
    String indent,
  ) {
    out.writeln('${indent}writer.writeArrayHeader($valueExpr.length);');
    out.writeln('${indent}for (final item in $valueExpr) {');
    _emitCborWriteValue(
      out,
      elem,
      'item',
      typeParams,
      currentLibrary,
      indent: '$indent  ',
    );
    out.writeln('$indent}');
  }

  /// Emits CBOR map encoding for [keyType] and [valueType] entries from
  /// [valueExpr] into [out] at [indent], honoring [typeParams] and
  /// [currentLibrary].
  void _emitCborWriteMap(
    StringBuffer out,
    DartType keyType,
    DartType valueType,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary,
    String indent,
  ) {
    out.writeln('${indent}writer.writeMapHeader($valueExpr.length);');
    out.writeln('${indent}for (final entry in $valueExpr.entries) {');
    _emitCborWriteValue(
      out,
      keyType,
      'entry.key',
      typeParams,
      currentLibrary,
      indent: '$indent  ',
    );
    _emitCborWriteValue(
      out,
      valueType,
      'entry.value',
      typeParams,
      currentLibrary,
      indent: '$indent  ',
    );
    out.writeln('$indent}');
  }

  /// Returns a single CBOR write statement for scalar [type] and [valueExpr]
  /// using [typeParams], or `null`.
  String? _cborScalarWriteStmt(
    DartType type,
    String valueExpr,
    List<String> typeParams,
  ) {
    if (type is TypeParameterType && typeParams.contains(type.element.name)) {
      return 'writer.writeRawBytes(toCbor${type.element.name}($valueExpr));';
    }
    if (ModelInspector.isCoreType(type, 'String')) {
      return 'writer.writeString($valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'DateTime')) {
      return 'writer.writeDateTime($valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'int')) {
      return 'writer.writeInt($valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'double')) {
      return 'writer.writeDouble($valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'bool')) {
      return 'writer.writeBool($valueExpr);';
    }
    if (ModelInspector.isUint8List(type)) {
      return 'writer.writeBytes($valueExpr);';
    }
    if (ModelInspector.inspectEnum(type) != null) {
      return 'writer.writeString($valueExpr.name);';
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Returns whether [type] is `dart:core` `List`.
  bool _isList(DartType type) => ModelInspector.isCoreType(type, 'List');

  /// Returns whether [type] is `dart:core` `Map`.
  bool _isMap(DartType type) => ModelInspector.isCoreType(type, 'Map');

  /// Returns whether [type] supports Protobuf packed repeated encoding.
  bool _isProtoPackable(DartType type) =>
      ModelInspector.isCoreType(type, 'int') ||
      ModelInspector.isCoreType(type, 'bool') ||
      ModelInspector.isCoreType(type, 'double') ||
      ModelInspector.inspectEnum(type) != null;

  /// Returns the display source string for [type].
  String _typeString(DartType type) => type.getDisplayString();

  /// Returns the default initializer expression for [type] with [typeParams].
  String _defaultExpr(DartType type, List<String> typeParams) {
    if (type.nullabilitySuffix == NullabilitySuffix.question) return 'null';
    if (ModelInspector.isCoreType(type, 'String')) return "''";
    if (ModelInspector.isCoreType(type, 'int')) return '0';
    if (ModelInspector.isCoreType(type, 'double')) return '0.0';
    if (ModelInspector.isCoreType(type, 'bool')) return 'false';
    if (ModelInspector.isCoreType(type, 'DateTime')) {
      return 'DateTime.fromMillisecondsSinceEpoch(0)';
    }
    if (ModelInspector.isUint8List(type)) return 'Uint8List(0)';
    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) {
      return enumSpec.hasUnknown
          ? '${enumSpec.name}.unknown'
          : '${enumSpec.name}.${enumSpec.wireConstants.first}';
    }
    throw StateError(
      'Non-nullable field of type ${type.getDisplayString()} has no default value '
      'for Protobuf/CBOR decoding; mark it nullable or add a default.',
    );
  }

  /// Builds the constructor invocation for [model] mapping field names via
  /// [varNames] and enforcing [requiredNestedFields].
  String _constructorCall(
    ClassElement model,
    Map<String, String> varNames,
    Set<String> requiredNestedFields,
  ) {
    final ctor = model.unnamedConstructor;
    if (ctor == null) {
      throw StateError('${model.displayName} has no unnamed constructor.');
    }
    final args = <String>[];
    for (final param in ctor.formalParameters) {
      final paramName = param.displayName;
      var value = varNames[paramName];
      if (value == null) {
        if (param.isRequired) {
          throw StateError(
            'Constructor parameter "$paramName" of ${model.displayName} '
            'has no matching serialized field.',
          );
        }
        continue;
      }
      if (requiredNestedFields.contains(paramName)) {
        value =
            '$value ?? (throw const FormatException(\'Missing required field "$paramName"\'))';
      }
      if (param.isNamed) {
        args.add('$paramName: $value');
      } else {
        args.add(value);
      }
    }
    return '${model.displayName}(${args.join(', ')})';
  }
}
