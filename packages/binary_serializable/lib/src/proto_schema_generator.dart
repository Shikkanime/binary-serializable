import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'model_inspector.dart';

/// Legacy generator emitting one `<model>.proto.dart` schema library per `@ProtoMessage` model.
class ProtoSchemaGenerator extends Generator {
  static const _runtimeImport =
      'package:binary_annotation/binary_annotation.dart';

  @override
  String? generate(LibraryReader library, BuildStep buildStep) {
    final models = library.classes
        .where(
          (element) =>
              ModelInspector.protoMessageChecker.hasAnnotationOf(element),
        )
        .toList();
    if (models.isEmpty) return null;

    final selfUri = _selfProtoUri(buildStep.inputId);
    final messageImports = <String>{};
    final declarations = StringBuffer();

    for (final model in models) {
      declarations.writeln(_schemaFor(model, selfUri, messageImports));
      declarations.writeln();
    }

    final imports = [_runtimeImport, ...messageImports.toList()..sort()];
    return '${imports.map((uri) => "import '$uri';").join('\n')}\n\n'
        '${declarations.toString().trimRight()}\n';
  }

  /// Emits the `ProtoSchema` declaration for [model], tracking cross-file
  /// [imports] relative to [selfUri].
  String _schemaFor(ClassElement model, String selfUri, Set<String> imports) {
    final specs = ModelInspector.inspectFields(model);
    final buffer = StringBuffer()
      ..writeln(
        '/// Protobuf schema of ${model.displayName}, mirroring the Kotlin DTO field order.',
      )
      ..writeln('const ${_schemaName(model.displayName)} = ProtoSchema({');

    for (final spec in specs) {
      buffer.writeln(
        '  ${spec.number}: ${_fieldLiteral(spec, selfUri, imports)},',
      );
    }

    buffer.writeln('});');
    return buffer.toString().trimRight();
  }

  /// Emits a `ProtoField(...)` literal for [field], recording [imports] outside
  /// [selfUri].
  String _fieldLiteral(FieldSpec field, String selfUri, Set<String> imports) {
    final type = field.type;
    final nullable = type.nullabilitySuffix == NullabilitySuffix.question;

    if (ModelInspector.isCoreType(type, 'List')) {
      final argument = (type as InterfaceType).typeArguments.singleOrNull;
      final enumSpec = ModelInspector.inspectEnum(argument);
      if (enumSpec != null) {
        return _literal(
          field.wireName,
          'enumeration',
          repeated: true,
          enumValues: enumSpec.wireConstants,
        );
      }
      final spec = _elementSpec(argument, field, selfUri, imports);
      return _literal(
        field.wireName,
        spec.kind,
        repeated: true,
        message: spec.message,
      );
    }

    final enumSpec = ModelInspector.inspectEnum(type);
    if (enumSpec != null) {
      return _literal(
        field.wireName,
        'enumeration',
        nullable: nullable,
        enumValues: enumSpec.wireConstants,
      );
    }

    final spec = _elementSpec(type, field, selfUri, imports);
    return _literal(
      field.wireName,
      spec.kind,
      nullable: nullable,
      message: spec.message,
    );
  }

  /// Maps element [type] of [field] to its Protobuf kind and message schema,
  /// adding external [imports] relative to [selfUri].
  ({String kind, String? message}) _elementSpec(
    DartType? type,
    FieldSpec field,
    String selfUri,
    Set<String> imports,
  ) {
    if (type == null) {
      throw StateError(
        'Cannot map field "${field.name}" of type unknown '
        'in ${field.element.enclosingElement.displayName} to a protobuf kind',
      );
    }
    final scalar = _scalarKind(type);
    if (scalar != null) return (kind: scalar, message: null);
    if (ModelInspector.isProtoMessage(type)) {
      final element = (type as InterfaceType).element as ClassElement;
      final uri = _generatedUri(element);
      if (uri != selfUri) imports.add(uri);
      return (kind: 'message', message: _schemaName(element.displayName));
    }
    throw StateError(
      'Cannot map field "${field.name}" of type ${type.getDisplayString()} '
      'in ${field.element.enclosingElement.displayName} to a protobuf kind',
    );
  }

  /// Returns the legacy `ProtoKind` name for scalar [type], or `null`.
  String? _scalarKind(DartType type) {
    if (ModelInspector.isCoreType(type, 'String') ||
        ModelInspector.isCoreType(type, 'DateTime')) {
      return 'string';
    }
    if (ModelInspector.isCoreType(type, 'int')) return 'integer';
    if (ModelInspector.isCoreType(type, 'double')) return 'floating';
    if (ModelInspector.isCoreType(type, 'bool')) return 'boolean';
    if (ModelInspector.isUint8List(type)) return 'bytes';
    return null;
  }

  /// Formats a `ProtoField` literal with [name], [kind], [repeated], [nullable],
  /// optional [enumValues], and optional nested [message].
  String _literal(
    String name,
    String kind, {
    bool repeated = false,
    bool nullable = false,
    List<String>? enumValues,
    String? message,
  }) {
    final arguments = StringBuffer(
      '${ModelInspector.quote(name)}, ProtoKind.$kind',
    );
    if (repeated) arguments.write(', repeated: true');
    if (nullable) arguments.write(', nullable: true');
    if (enumValues != null) {
      final list = enumValues.map(ModelInspector.quote).join(', ');
      arguments.write(', enumValues: [$list]');
    }
    if (message != null) arguments.write(', message: $message');
    return 'ProtoField($arguments)';
  }

  /// Computes the generated `.proto.dart` import URI for [type].
  String _generatedUri(ClassElement type) {
    final uri = type.library.uri;
    if (!uri.path.endsWith('.dart')) {
      throw StateError('Cannot locate the generated schema of ${type.name}');
    }
    final path =
        '${uri.path.substring(0, uri.path.length - '.dart'.length)}.proto.dart';
    if (uri.isScheme('package')) {
      return Uri(scheme: 'package', path: path).toString();
    }
    if (uri.isScheme('asset')) {
      return uri.pathSegments.last.replaceFirst('.dart', '.proto.dart');
    }
    throw StateError('Cannot locate the generated schema of ${type.name}');
  }

  /// Computes the `.proto.dart` URI corresponding to [inputId].
  String _selfProtoUri(AssetId inputId) {
    var path = inputId.path;
    if (path.startsWith('lib/')) {
      path = path.substring('lib/'.length);
      if (path.endsWith('.dart')) {
        path = '${path.substring(0, path.length - '.dart'.length)}.proto.dart';
      }
      return 'package:${inputId.package}/$path';
    }
    return inputId.pathSegments.last.replaceFirst('.dart', '.proto.dart');
  }

  /// Converts [className] to its lowerCamelCase `ProtoSchema` identifier.
  String _schemaName(String className) =>
      '${className[0].toLowerCase()}${className.substring(1)}ProtoSchema';
}
