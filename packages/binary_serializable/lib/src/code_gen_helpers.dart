import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';

import 'model_inspector.dart';

/// Shared code-generation helpers used by Protobuf and CBOR emitters.
abstract final class CodeGenHelpers {
  /// Returns whether [type] is `dart:core` `List`.
  static bool isList(DartType type) => ModelInspector.isCoreType(type, 'List');

  /// Returns whether [type] is `dart:core` `Map`.
  static bool isMap(DartType type) => ModelInspector.isCoreType(type, 'Map');

  /// Returns whether [type] supports Protobuf packed repeated encoding.
  static bool isProtoPackable(DartType type) =>
      ModelInspector.isCoreType(type, 'int') ||
      ModelInspector.isCoreType(type, 'bool') ||
      ModelInspector.isCoreType(type, 'double') ||
      ModelInspector.inspectEnum(type) != null;

  /// Returns the display source string for [type].
  static String typeString(DartType type) => type.getDisplayString();

  /// Returns the generic type declaration string for [typeParams].
  static String typeDecl(List<String> typeParams) =>
      typeParams.isEmpty ? '' : '<${typeParams.join(', ')}>';

  /// Emits local variable declarations for [fields] into [out] using
  /// [typeParams], returning field variable names and required nested fields.
  static ({Map<String, String> varNames, Set<String> requiredNestedFields})
  emitFieldLocals(
    StringBuffer out,
    List<FieldSpec> fields,
    List<String> typeParams,
  ) {
    final varNames = <String, String>{};
    final requiredNestedFields = <String>{};
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      final v = 'f$i';
      varNames[f.name] = v;
      final typeStr = typeString(f.type);
      if (f.nullable) {
        out.writeln('  $typeStr $v;');
      } else if (isList(f.type)) {
        final elemType = (f.type as InterfaceType).typeArguments.single;
        out.writeln('  final $v = <${typeString(elemType)}>[];');
      } else if (isMap(f.type)) {
        final args = (f.type as InterfaceType).typeArguments;
        out.writeln(
          '  final $v = <${typeString(args[0])}, ${typeString(args[1])}>{};',
        );
      } else if (ModelInspector.isBinarySerializable(f.type)) {
        requiredNestedFields.add(f.name);
        out.writeln('  $typeStr? $v;');
      } else {
        out.writeln('  $typeStr $v = ${defaultExpr(f.type, typeParams)};');
      }
    }
    return (varNames: varNames, requiredNestedFields: requiredNestedFields);
  }

  /// Returns the default initializer expression for [type] with [typeParams].
  static String defaultExpr(DartType type, List<String> typeParams) {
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
      'Non-nullable field of type ${type.getDisplayString()} has no default '
      'value for Protobuf/CBOR decoding; mark it nullable or add a default.',
    );
  }

  /// Builds the constructor invocation for [model] mapping field names via
  /// [varNames] and enforcing [requiredNestedFields].
  static String constructorCall(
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
      args.add(param.isNamed ? '$paramName: $value' : value);
    }
    return '${model.displayName}(${args.join(', ')})';
  }
}
