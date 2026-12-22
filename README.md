# binary_serializable

Code-generated **Protobuf** and **CBOR** serialization for Dart & Flutter mirroring
`kotlinx.serialization`, split into two packages inside a Dart Pub Workspace:

- **`packages/binary_annotation`** — zero-dependency runtime library (annotations, zero-copy
  `ProtobufReader`/`ProtobufWriter`, zero-dependency streaming RFC 8949 `CborReader`/`CborWriter`,
  fast ISO-8601 `DateTime` parser, and bug-fixed legacy `decodeProtobuf`/`pageSchema`).
- **`packages/binary_serializable`** — `dev_dependency` `build_runner` generator producing direct
  single-pass decoders and encoders (`_$ModelFromProtobuf`, `_$ModelToProtobuf`, `_$ModelFromCbor`,
  `_$ModelToCbor`) into the shared `*.g.dart` part file alongside `json_serializable`, plus the
  legacy `proto_schemas` (`*.proto.dart`) builder.

See **[ANALYSIS.md](ANALYSIS.md)** for full multi-runtime benchmarks across **Dart VM JIT**,
**Dart Native AOT**, and **V8 JavaScript (`dart2js -O2`)**.

## Headline Numbers (Large: 50 `SampleAnimeDetail`, 100 `DateTime`)

| Pipeline | Wire Size | Dart VM JIT | Native AOT | V8 JS (`dart2js -O2`) |
| --- | ---: | ---: | ---: | ---: |
| JSON (`utf8+jsonDecode+fromJson`) | 44,344 B | 899 µs | 874 µs | 545 µs |
| CBOR legacy (`package:cbor+normalize`) | 38,779 B | 2,227 µs | 2,488 µs | 6,925 µs |
| CBOR generated (1-pass streaming) | 38,779 B | 736 µs | 725 µs | 715 µs |
| **Protobuf generated (1-pass zero-copy)** | **24,739 B** | **594 µs** | **593 µs** | **240 µs (2.3× faster than `JSON.parse`)** |

## Usage

Add `binary_annotation` as a runtime dependency and `binary_serializable` + `build_runner` as
`dev_dependencies`:

```yaml
dependencies:
  binary_annotation:
    git:
      url: https://github.com/Shikkanime/binary-serializable.git
      path: packages/binary_annotation

dev_dependencies:
  binary_serializable:
    git:
      url: https://github.com/Shikkanime/binary-serializable.git
      path: packages/binary_serializable
  build_runner: ^2.16.0
```

Annotate your models matching the Kotlin DTO declaration order:

```dart
import 'dart:typed_data';
import 'package:binary_annotation/binary_annotation.dart';

part 'anime_summary_model.g.dart';

@BinarySerializable()
class AnimeSummaryModel {
  final String id;
  final String title;
  final String normalizedTitle;
  final List<Platform> platforms;
  final int localizationCount;

  const AnimeSummaryModel(
    this.id,
    this.title,
    this.normalizedTitle,
    this.platforms,
    this.localizationCount,
  );

  factory AnimeSummaryModel.fromProtobuf(Uint8List bytes) =>
      _$AnimeSummaryModelFromProtobuf(bytes);
  Uint8List toProtobuf() => _$AnimeSummaryModelToProtobuf(this);

  factory AnimeSummaryModel.fromCbor(Uint8List bytes) =>
      _$AnimeSummaryModelFromCbor(bytes);
  Uint8List toCbor() => _$AnimeSummaryModelToCbor(this);
}
```

### Supported Annotations & Types

- **Annotations:** `@BinarySerializable(...)`, `@BinaryField(number:, name:)`, `@ProtoSigned()`
  (ZigZag), `@ProtoFixed()` (fixed64), `@ProtoNumber(n)`, `@ProtoOrder(n)`, and legacy
  `@ProtoMessage()`. Also honours `@JsonKey(name:)` automatically without depending on
  `json_annotation`.
- **Generic envelopes:** `@BinarySerializable(genericArgumentFactories: true)` (e.g.
  `PagedResult<T>`).
- **Types:** `String`, `DateTime`, `int` (varint / negative two's complement / ZigZag / fixed64),
  `double` (float64 / float32), `bool`, `Uint8List`, enums (`unknown` fallback excluded), `List<T>`
  (packed & unpacked on Protobuf), `Map<K, V>`, same-file & cross-file nested
  `@BinarySerializable` models, and nullable fields.

## Development

```bash
dart pub get
(cd packages/binary_serializable && dart run build_runner build)
dart format --output=none --set-exit-if-changed .
(cd packages/binary_annotation && dart analyze --fatal-infos && dart test)
(cd packages/binary_serializable && dart analyze --fatal-infos && dart test)
```

Run the multi-runtime benchmark:

```bash
cd packages/binary_serializable
dart run benchmark/decoding_benchmark.dart
dart compile exe benchmark/decoding_benchmark.dart -o /tmp/bench && /tmp/bench
dart compile js -O2 benchmark/decoding_benchmark.dart -o /tmp/bench.js && node /tmp/bench.js
```

## License

Apache License 2.0 — see [LICENSE](LICENSE).
