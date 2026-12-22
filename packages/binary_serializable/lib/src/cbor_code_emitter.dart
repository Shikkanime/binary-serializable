import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

import 'code_gen_helpers.dart';
import 'model_inspector.dart';

/// Emits single-pass CBOR decoders and encoders for `@BinarySerializable` models.
class CborCodeEmitter {
  /// Creates a [CborCodeEmitter].
  const CborCodeEmitter();

  /// Emits CBOR decoder helpers for [model] and [fields] into [out], honoring
  /// [typeParams] and [currentLibrary].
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
        .map((tp) => ', $tp Function(Uint8List) fromCbor$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', fromCbor$tp').join();

    out.writeln(
      '$name$tDecl _\$${name}FromCbor$tDecl(Uint8List bytes$factoryParams) => '
      '_\$${name}ReadCbor$tDecl(CborReader(bytes)$factoryCallArgs);',
    );
    out.writeln();

    out.writeln(
      '$name$tDecl _\$${name}ReadCbor$tDecl(CborReader reader$factoryParams) {',
    );

    final locals = CodeGenHelpers.emitFieldLocals(out, fields, typeParams);
    out.writeln('  reader.readMap((key) {');
    out.writeln('    switch (key) {');
    for (final f in fields) {
      out.writeln('      case ${ModelInspector.quote(f.wireName)}:');
      _emitReadCase(
        out,
        f,
        locals.varNames[f.name]!,
        typeParams,
        currentLibrary,
      );
    }
    out.writeln('      default:');
    out.writeln('        reader.skip();');
    out.writeln('    }');
    out.writeln('  });');
    out.writeln(
      '  return ${CodeGenHelpers.constructorCall(model, locals.varNames, locals.requiredNestedFields)};',
    );
    out.writeln('}');
  }

  /// Emits one CBOR switch case reading [field] into [target] inside [out],
  /// honoring [typeParams] and [currentLibrary].
  void _emitReadCase(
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
      _emitReadValueBody(
        out,
        type,
        target,
        typeParams,
        currentLibrary,
        indent: '          ',
        allocateCollection: true,
      );
      out.writeln('        }');
      return;
    }

    _emitReadValueBody(
      out,
      type,
      target,
      typeParams,
      currentLibrary,
      indent: '        ',
      allocateCollection: false,
    );
  }

  /// Emits CBOR decoding body for [type] into [target] inside [out] at
  /// [indent], using [typeParams], [currentLibrary], and [allocateCollection].
  void _emitReadValueBody(
    StringBuffer out,
    DartType type,
    String target,
    List<String> typeParams,
    LibraryElement currentLibrary, {
    required String indent,
    required bool allocateCollection,
  }) {
    if (CodeGenHelpers.isList(type)) {
      final elem = (type as InterfaceType).typeArguments.single;
      final listVar = allocateCollection ? 'list' : target;
      if (allocateCollection) {
        out.writeln(
          '${indent}final list = <${CodeGenHelpers.typeString(elem)}>[];',
        );
      }
      out.writeln(
        '${indent}reader.readArray(() => $listVar.add(${_readValueExpr(elem, typeParams, currentLibrary)}));',
      );
      if (allocateCollection) out.writeln('$indent$target = list;');
      return;
    }
    if (CodeGenHelpers.isMap(type)) {
      final args = (type as InterfaceType).typeArguments;
      final mapVar = allocateCollection ? 'map' : target;
      if (allocateCollection) {
        out.writeln(
          '${indent}final map = <${CodeGenHelpers.typeString(args[0])}, ${CodeGenHelpers.typeString(args[1])}>{};',
        );
      }
      out.writeln('${indent}reader.readTypedMap(() {');
      out.writeln(
        '$indent  final mapKey = ${_readValueExpr(args[0], typeParams, currentLibrary)};',
      );
      out.writeln(
        '$indent  $mapVar[mapKey] = ${_readValueExpr(args[1], typeParams, currentLibrary)};',
      );
      out.writeln('$indent});');
      if (allocateCollection) out.writeln('$indent$target = map;');
      return;
    }
    out.writeln(
      '$indent$target = ${_readValueExpr(type, typeParams, currentLibrary)};',
    );
  }

  /// Builds a Dart expression reading CBOR [type] with [typeParams] and
  /// [currentLibrary].
  String _readValueExpr(
    DartType type,
    List<String> typeParams,
    LibraryElement currentLibrary,
  ) {
    if (type is TypeParameterType && typeParams.contains(type.element.name)) {
      return 'fromCbor${type.element.name}(reader.readRawItemView())';
    }
    final scalar = _scalarReadExpr(type);
    if (scalar != null) return scalar;
    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) return _enumDecodeExpr(enumSpec);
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
  String? _scalarReadExpr(DartType type) {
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
  String _enumDecodeExpr(EnumSpec spec) {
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

  /// Emits CBOR encoder helpers for [model] and [fields] into [out], honoring
  /// [typeParams] and [currentLibrary].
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
        .map((tp) => ', Uint8List Function($tp) toCbor$tp')
        .join();
    final factoryCallArgs = typeParams.map((tp) => ', toCbor$tp').join();

    out.writeln(
      'Uint8List _\$${name}ToCbor$tDecl($name$tDecl instance$factoryParams) {',
    );
    out.writeln('  final writer = CborWriter();');
    out.writeln('  _\$${name}WriteCbor(writer, instance$factoryCallArgs);');
    out.writeln('  return writer.toBytes();');
    out.writeln('}');
    out.writeln();

    out.writeln(
      'void _\$${name}WriteCbor$tDecl('
      'CborWriter writer, $name$tDecl instance$factoryParams) {',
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
        _emitWriteValue(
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
        _emitWriteValue(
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
  void _emitWriteValue(
    StringBuffer out,
    DartType type,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary, {
    required String indent,
  }) {
    if (CodeGenHelpers.isList(type)) {
      final elem = (type as InterfaceType).typeArguments.single;
      _emitWriteList(out, elem, valueExpr, typeParams, currentLibrary, indent);
      return;
    }
    if (CodeGenHelpers.isMap(type)) {
      final args = (type as InterfaceType).typeArguments;
      _emitWriteMap(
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
    final scalar = _scalarWriteStmt(type, valueExpr, typeParams);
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
  void _emitWriteList(
    StringBuffer out,
    DartType elem,
    String valueExpr,
    List<String> typeParams,
    LibraryElement currentLibrary,
    String indent,
  ) {
    out.writeln('${indent}writer.writeArrayHeader($valueExpr.length);');
    out.writeln('${indent}for (final item in $valueExpr) {');
    _emitWriteValue(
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
  void _emitWriteMap(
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
    _emitWriteValue(
      out,
      keyType,
      'entry.key',
      typeParams,
      currentLibrary,
      indent: '$indent  ',
    );
    _emitWriteValue(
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
  String? _scalarWriteStmt(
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
}
