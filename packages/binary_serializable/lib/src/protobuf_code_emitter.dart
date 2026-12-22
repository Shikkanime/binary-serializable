import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';

import 'code_gen_helpers.dart';
import 'model_inspector.dart';

/// Emits single-pass Protobuf decoders and encoders for `@BinarySerializable`
/// models.
class ProtobufCodeEmitter {
  /// Creates a [ProtobufCodeEmitter].
  const ProtobufCodeEmitter();

  /// Emits Protobuf decoder helpers for [model] and [fields] into [out],
  /// passing [typeParams] and resolving nested types against [currentLibrary].
  void emitDecoder(
    StringBuffer out,
    ClassElement model,
    List<FieldSpec> fields,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final name = model.displayName;
    final tDecl = CodeGenHelpers.typeDecl(typeParams);
    final factoryParams = typeParams
        .map((tp) => ', $tp Function(Uint8List) fromProtobuf$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', fromProtobuf$tp').join();

    // Public-facing entry point taking Uint8List.
    out.writeln(
      '$name$tDecl _\$${name}FromProtobuf$tDecl(Uint8List bytes$factoryParams) => '
      '_\$${name}ReadProtobuf$tDecl(ProtobufReader(bytes), bytes.length$factoryCallArgs);',
    );
    out.writeln();

    // Internal range-based reader allowing zero-copy nested message decoding.
    out.writeln(
      '$name$tDecl _\$${name}ReadProtobuf$tDecl('
      'ProtobufReader reader, int end$factoryParams) {',
    );

    final locals = CodeGenHelpers.emitFieldLocals(out, fields, typeParams);
    out.writeln('  while (reader.offset < end) {');
    out.writeln('    final key = reader.readVarint();');
    out.writeln('    final wire = key & 7;');
    out.writeln('    switch (key >> 3) {');

    for (final f in fields) {
      out.writeln('      case ${f.number}:');
      _emitReadCase(
        out,
        f,
        locals.varNames[f.name]!,
        typeParams,
        currentLibrary,
      );
    }

    out.writeln('      default:');
    out.writeln('        reader.skip(wire);');
    out.writeln('    }');
    out.writeln('  }');
    out.writeln(
      '  return ${CodeGenHelpers.constructorCall(model, locals.varNames, locals.requiredNestedFields)};',
    );
    out.writeln('}');
  }

  /// Emits one Protobuf switch case reading [field] into [target] inside [out],
  /// honoring [typeParams] and [currentLibrary].
  void _emitReadCase(
    StringBuffer out,
    FieldSpec field,
    String target,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final type = field.type;
    if (CodeGenHelpers.isList(type)) {
      _emitReadListCase(out, type, field, target, typeParams, currentLibrary);
      return;
    }
    if (CodeGenHelpers.isMap(type)) {
      _emitReadMapCase(out, type, target, typeParams, currentLibrary);
      return;
    }
    if (ModelInspector.isCoreType(type, 'double')) {
      out.writeln(
        '        $target = wire == 5 ? reader.readFloat() : reader.readDouble();',
      );
      return;
    }
    out.writeln(
      '        $target = ${_readValueExpr(type, field.intMode, typeParams, currentLibrary, "wire")};',
    );
  }

  /// Emits list decoding for [field] of [type] into [target] in [out], using
  /// [typeParams] and [currentLibrary].
  void _emitReadListCase(
    StringBuffer out,
    DartType type,
    FieldSpec field,
    String target,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final elem = (type as InterfaceType).typeArguments.single;
    final readExpr = _readValueExpr(
      elem,
      field.intMode,
      typeParams,
      currentLibrary,
      null,
    );
    if (!CodeGenHelpers.isProtoPackable(elem)) {
      out.writeln('        $target.add($readExpr);');
      return;
    }
    out.writeln('        if (wire == 2) {');
    out.writeln('          final packedEnd = reader.pushLimit();');
    out.writeln('          while (reader.offset < packedEnd) {');
    out.writeln('            $target.add($readExpr);');
    out.writeln('          }');
    out.writeln('        } else {');
    out.writeln('          $target.add($readExpr);');
    out.writeln('        }');
  }

  /// Emits map-entry decoding for [type] into [target] in [out], using
  /// [typeParams] and [currentLibrary].
  void _emitReadMapCase(
    StringBuffer out,
    DartType type,
    String target,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final args = (type as InterfaceType).typeArguments;
    final kType = args[0];
    final vType = args[1];
    final kDefault = CodeGenHelpers.defaultExpr(kType, typeParams);
    final vIsNested =
        ModelInspector.isBinarySerializable(vType) &&
        vType.nullabilitySuffix != NullabilitySuffix.question;
    out.writeln('        final mEnd = reader.pushLimit();');
    out.writeln('        var mapKey = $kDefault;');
    if (vIsNested) {
      out.writeln('        ${CodeGenHelpers.typeString(vType)}? mapVal;');
    } else {
      final vDefault = CodeGenHelpers.defaultExpr(vType, typeParams);
      out.writeln('        var mapVal = $vDefault;');
    }
    out.writeln('        while (reader.offset < mEnd) {');
    out.writeln('          final mk = reader.readVarint();');
    out.writeln('          switch (mk >> 3) {');
    out.writeln(
      '            case 1: mapKey = ${_readValueExpr(kType, IntWireMode.varint, typeParams, currentLibrary, null)};',
    );
    out.writeln(
      '            case 2: mapVal = ${_readValueExpr(vType, IntWireMode.varint, typeParams, currentLibrary, null)};',
    );
    out.writeln('            default: reader.skip(mk & 7);');
    out.writeln('          }');
    out.writeln('        }');
    if (vIsNested) {
      out.writeln('        if (mapVal != null) $target[mapKey] = mapVal;');
    } else {
      out.writeln('        $target[mapKey] = mapVal;');
    }
  }

  /// Builds a Dart expression reading [type] with [intMode], [typeParams],
  /// [currentLibrary], and optional [wireVar] from `reader`.
  String _readValueExpr(
    DartType type,
    IntWireMode intMode,
    List<String> typeParams,
    LibraryElement currentLibrary,
    String? wireVar,
  ) {
    if (type is TypeParameterType && typeParams.contains(type.element.name)) {
      return 'fromProtobuf${type.element.name}(reader.readBytesView())';
    }
    final scalar = _scalarReadExpr(type, intMode, wireVar);
    if (scalar != null) return scalar;
    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) return _enumDecodeExpr(enumSpec);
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
  String? _scalarReadExpr(DartType type, IntWireMode intMode, String? wireVar) {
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
  String _enumDecodeExpr(EnumSpec spec) {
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

  /// Emits Protobuf encoder helpers for [model] and [fields] into [out],
  /// honoring [typeParams] and [currentLibrary].
  void emitEncoder(
    StringBuffer out,
    ClassElement model,
    List<FieldSpec> fields,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    final name = model.displayName;
    final tDecl = CodeGenHelpers.typeDecl(typeParams);
    final factoryParams = typeParams
        .map((tp) => ', Uint8List Function($tp) toProtobuf$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', toProtobuf$tp').join();

    out.writeln(
      'Uint8List _\$${name}ToProtobuf$tDecl($name$tDecl instance$factoryParams) {',
    );
    out.writeln('  final writer = ProtobufWriter();');
    out.writeln('  _\$${name}WriteProtobuf(writer, instance$factoryCallArgs);');
    out.writeln('  return writer.toBytes();');
    out.writeln('}');
    out.writeln();

    out.writeln(
      'void _\$${name}WriteProtobuf$tDecl('
      'ProtobufWriter writer, $name$tDecl instance$factoryParams) {',
    );
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      final accessor = 'instance.${f.name}';
      final varName = f.nullable ? 'v$i' : accessor;
      if (f.nullable) {
        out.writeln('  final $varName = $accessor;');
        out.writeln('  if ($varName != null) {');
        _emitWriteField(
          out,
          f,
          varName,
          typeParams,
          currentLibrary,
          indent: '    ',
        );
        out.writeln('  }');
      } else {
        _emitWriteField(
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
  void _emitWriteField(
    StringBuffer out,
    FieldSpec field,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary, {
    required String indent,
  }) {
    final type = field.type;
    if (CodeGenHelpers.isList(type)) {
      final elem = (type as InterfaceType).typeArguments.single;
      out.writeln('${indent}for (final item in $valueExpr) {');
      _emitWriteSingle(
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

    if (CodeGenHelpers.isMap(type)) {
      final args = (type as InterfaceType).typeArguments;
      out.writeln('${indent}for (final entry in $valueExpr.entries) {');
      out.writeln('$indent  writer.writeNested(${field.number}, (nested) {');
      _emitWriteSingle(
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
      _emitWriteSingle(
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

    _emitWriteSingle(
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
  void _emitWriteSingle(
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
    final scalar = _scalarWriteStmt(
      fieldNumber,
      type,
      intMode,
      valueExpr,
      typeParams,
      writerVar,
    );
    if (scalar != null) {
      out.writeln('$indent$scalar');
      return;
    }
    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) {
      out.writeln(
        '$indent$writerVar.writeInt($fieldNumber, ${_enumEncodeExpr(enumSpec, valueExpr)});',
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

  /// Returns a single write statement for scalar [type] at [fieldNumber] with
  /// [intMode], [valueExpr], [typeParams], and [writerVar], or `null`.
  String? _scalarWriteStmt(
    int fieldNumber,
    DartType type,
    IntWireMode intMode,
    String valueExpr,
    List<String> typeParams,
    String writerVar,
  ) {
    if (type is TypeParameterType && typeParams.contains(type.element.name)) {
      return '$writerVar.writeRawMessage($fieldNumber, toProtobuf${type.element.name}($valueExpr));';
    }
    if (ModelInspector.isCoreType(type, 'String')) {
      return '$writerVar.writeString($fieldNumber, $valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'DateTime')) {
      return '$writerVar.writeDateTime($fieldNumber, $valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'bool')) {
      return '$writerVar.writeBool($fieldNumber, $valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'int')) {
      final method = switch (intMode) {
        IntWireMode.varint => 'writeInt',
        IntWireMode.signedZigZag => 'writeSignedInt',
        IntWireMode.fixed64 => 'writeFixedInt',
      };
      return '$writerVar.$method($fieldNumber, $valueExpr);';
    }
    if (ModelInspector.isCoreType(type, 'double')) {
      return '$writerVar.writeDouble($fieldNumber, $valueExpr);';
    }
    if (ModelInspector.isUint8List(type)) {
      return '$writerVar.writeBytes($fieldNumber, $valueExpr);';
    }
    return null;
  }

  /// Builds a switch expression encoding enum [spec] from [valueExpr].
  String _enumEncodeExpr(EnumSpec spec, String valueExpr) {
    final cases = [
      for (var i = 0; i < spec.wireConstants.length; i++)
        '${spec.name}.${spec.wireConstants[i]} => $i',
      if (spec.hasUnknown) '${spec.name}.unknown => 0',
    ].join(', ');
    return 'switch ($valueExpr) { $cases }';
  }
}
