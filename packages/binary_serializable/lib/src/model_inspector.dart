import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:binary_annotation/binary_annotation.dart';
import 'package:source_gen/source_gen.dart';

/// Wire integer encoding strategy for `int` fields on Protobuf.
enum IntWireMode { varint, signedZigZag, fixed64 }

/// Metadata for a Dart enum mirroring a Kotlin enum.
class EnumSpec {
  /// Creates an [EnumSpec] with [name], [wireConstants], and [hasUnknown].
  const EnumSpec({
    required this.name,
    required this.wireConstants,
    required this.hasUnknown,
  });

  /// Dart enum type name.
  final String name;

  /// Ordered wire constant names excluding `unknown`.
  final List<String> wireConstants;

  /// Whether the enum declares an `unknown` fallback constant.
  final bool hasUnknown;
}

/// Metadata for a single serialized field of a model class.
class FieldSpec {
  /// Creates a [FieldSpec] from [element] with [name], [wireName], [number],
  /// [type], [nullable], and [intMode].
  const FieldSpec({
    required this.element,
    required this.name,
    required this.wireName,
    required this.number,
    required this.type,
    required this.nullable,
    required this.intMode,
  });

  /// Backing analyzer element for this field.
  final FieldElement element;

  /// Dart field identifier name.
  final String name;

  /// Wire key name used by CBOR and map encoders.
  final String wireName;

  /// Assigned Protobuf field number.
  final int number;

  /// Static Dart type of the field.
  final DartType type;

  /// Whether the field type is nullable.
  final bool nullable;

  /// Protobuf integer wire encoding strategy.
  final IntWireMode intMode;
}

/// Shared analyzer utilities for inspecting `@BinarySerializable` and `@ProtoMessage` classes.
class ModelInspector {
  /// Type checker matching [BinarySerializable].
  static final binarySerializableChecker = TypeChecker.typeNamed(
    BinarySerializable,
  );

  /// Type checker matching [BinaryField].
  static final binaryFieldChecker = TypeChecker.typeNamed(BinaryField);

  /// Type checker matching [ProtoSigned].
  static final protoSignedChecker = TypeChecker.typeNamed(ProtoSigned);

  /// Type checker matching [ProtoFixed].
  static final protoFixedChecker = TypeChecker.typeNamed(ProtoFixed);

  /// Type checker matching [ProtoMessage].
  static final protoMessageChecker = TypeChecker.typeNamed(ProtoMessage);

  /// Type checker matching [ProtoNumber].
  static final protoNumberChecker = TypeChecker.typeNamed(ProtoNumber);

  /// Type checker matching [ProtoOrder].
  static final protoOrderChecker = TypeChecker.typeNamed(ProtoOrder);

  /// Returns non-static, non-private instance fields declared on [model].
  static List<FieldElement> instanceFields(ClassElement model) => model.fields
      .where(
        (field) =>
            !field.isStatic &&
            field.isOriginDeclaration &&
            !field.displayName.startsWith('_'),
      )
      .toList();

  /// Resolves field specs for [model] ordered by Protobuf field number.
  static List<FieldSpec> inspectFields(ClassElement model) {
    final fields = instanceFields(model);
    final numbers = resolveFieldNumbers(model, fields);
    final specs = [
      for (final entry in numbers)
        FieldSpec(
          element: entry.key,
          name: entry.key.displayName,
          wireName: resolveWireName(entry.key),
          number: entry.value,
          type: entry.key.type,
          nullable:
              entry.key.type.nullabilitySuffix == NullabilitySuffix.question,
          intMode: resolveIntWireMode(entry.key),
        ),
    ];
    return specs;
  }

  /// Resolves field numbers for [fields] of [model] using explicit
  /// annotations or 1-based declaration order.
  static List<MapEntry<FieldElement, int>> resolveFieldNumbers(
    ClassElement model,
    List<FieldElement> fields,
  ) {
    final annotated = <FieldElement, int>{};
    for (final field in fields) {
      final explicit = _readExplicitNumber(field, model);
      if (explicit != null) annotated[field] = explicit;
    }

    if (annotated.isNotEmpty && annotated.length != fields.length) {
      throw StateError(
        '@ProtoNumber / @BinaryField(number:) must annotate every field of '
        '${model.displayName} or none',
      );
    }

    final numbers = annotated.isEmpty
        ? {
            for (var index = 0; index < fields.length; index++)
              fields[index]: index + 1,
          }
        : annotated;

    final seen = <int>{};
    for (final number in numbers.values) {
      if (!seen.add(number)) {
        throw StateError(
          'Duplicate Protobuf field number $number in ${model.displayName}',
        );
      }
    }

    final entries = numbers.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return entries;
  }

  /// Reads an explicit Protobuf field number from [field] on [model], if any.
  static int? _readExplicitNumber(FieldElement field, ClassElement model) {
    final binaryAnn = binaryFieldChecker.firstAnnotationOf(field);
    if (binaryAnn != null) {
      final numValue = binaryAnn.getField('number')?.toIntValue();
      if (numValue != null) return numValue;
    }
    final protoAnn = protoNumberChecker.firstAnnotationOf(field);
    if (protoAnn != null) {
      final numValue = protoAnn.getField('number')?.toIntValue();
      if (numValue == null) {
        throw StateError(
          '@ProtoNumber on "${model.displayName}.${field.name}" requires an int',
        );
      }
      return numValue;
    }
    return null;
  }

  /// Resolves the CBOR / map wire key name for [field]:
  /// `@BinaryField(name:)` > `@JsonKey(name:)` > Dart field name.
  static String resolveWireName(FieldElement field) {
    final binaryAnn = binaryFieldChecker.firstAnnotationOf(field);
    final binaryName = binaryAnn?.getField('name')?.toStringValue();
    if (binaryName != null && binaryName.isNotEmpty) return binaryName;

    final jsonKeyAnn = _findAnnotationByName(field, 'JsonKey');
    final jsonName = jsonKeyAnn?.getField('name')?.toStringValue();
    if (jsonName != null && jsonName.isNotEmpty) return jsonName;

    return field.displayName;
  }

  /// Finds the first annotation named [name] attached to [element].
  static DartObject? _findAnnotationByName(Element element, String name) {
    for (final meta in element.metadata.annotations) {
      final obj = meta.computeConstantValue();
      if (obj?.type?.element?.name == name) return obj;
    }
    return null;
  }

  /// Determines the Protobuf integer wire encoding for [field].
  static IntWireMode resolveIntWireMode(FieldElement field) {
    if (protoFixedChecker.hasAnnotationOf(field)) return IntWireMode.fixed64;
    if (protoSignedChecker.hasAnnotationOf(field)) {
      return IntWireMode.signedZigZag;
    }
    return IntWireMode.varint;
  }

  /// Reads enum metadata for [type] respecting `@ProtoOrder(n)` and excluding
  /// `unknown`.
  static EnumSpec? inspectEnum(DartType? type) {
    if (type is! InterfaceType) return null;
    final element = type.element;
    if (element is! EnumElement) return null;

    final allConstants = element.fields.where((f) => f.isEnumConstant).toList();
    final hasUnknown = allConstants.any((f) => f.displayName == 'unknown');
    final wireConstants = allConstants
        .where((f) => f.displayName != 'unknown')
        .toList();
    if (wireConstants.isEmpty) return null;

    final ranks = <FieldElement, int>{};
    for (final constant in wireConstants) {
      final object = protoOrderChecker.firstAnnotationOf(constant);
      if (object == null) continue;
      final order = object.getField('order')?.toIntValue();
      if (order == null) {
        throw StateError(
          '@ProtoOrder on ${element.displayName}.${constant.name} requires an int',
        );
      }
      ranks[constant] = order;
    }

    if (ranks.isNotEmpty && ranks.length != wireConstants.length) {
      throw StateError(
        '@ProtoOrder must annotate every wire constant of '
        '${element.displayName} or none',
      );
    }

    final orderedNames = ranks.isEmpty
        ? wireConstants.map((f) => f.displayName).toList()
        : _sortByRank(element, ranks);

    return EnumSpec(
      name: element.displayName,
      wireConstants: orderedNames,
      hasUnknown: hasUnknown,
    );
  }

  /// Sorts enum constants of [element] by explicit [ranks], rejecting duplicates.
  static List<String> _sortByRank(
    EnumElement element,
    Map<FieldElement, int> ranks,
  ) {
    final seen = <int>{};
    for (final order in ranks.values) {
      if (!seen.add(order)) {
        throw StateError(
          'Duplicate @ProtoOrder rank $order in ${element.displayName}',
        );
      }
    }
    final sorted = ranks.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return sorted.map((entry) => entry.key.displayName).toList();
  }

  /// Checks whether [type] is `dart:core` type [name] (`String`, `int`, ...).
  static bool isCoreType(DartType? type, String name) =>
      type is InterfaceType &&
      type.element.name == name &&
      type.element.library.uri.isScheme('dart');

  /// Checks whether [type] is `dart:typed_data` `Uint8List`.
  static bool isUint8List(DartType? type) =>
      type is InterfaceType &&
      type.element.name == 'Uint8List' &&
      type.element.library.uri.toString().startsWith('dart:typed_data');

  /// Checks whether [type] is a class annotated with `@BinarySerializable`.
  static bool isBinarySerializable(DartType? type) {
    if (type is! InterfaceType) return false;
    final el = type.element;
    return el is ClassElement && binarySerializableChecker.hasAnnotationOf(el);
  }

  /// Checks whether [type] is a class annotated with `@ProtoMessage`.
  static bool isProtoMessage(DartType? type) {
    if (type is! InterfaceType) return false;
    final el = type.element;
    return el is ClassElement && protoMessageChecker.hasAnnotationOf(el);
  }

  /// Escapes [value] as a Dart single-quoted string literal.
  static String quote(String value) =>
      "'${value.replaceAll('\\', '\\\\').replaceAll("'", "\\'").replaceAll('\$', '\\\$')}'";
}
