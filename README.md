# binary_serializable

Code-generated **Protobuf** and **CBOR** serialization for Dart & Flutter mirroring
`kotlinx.serialization`, extracted from `shikkanime-core` along with end-to-end decoding benchmarks
and a performance analysis.

See **[ANALYSIS.md](ANALYSIS.md)** for measured decoding timings, bottleneck breakdown, bugs found,
and the prioritized improvement roadmap.

## Status

This repository is the initial standalone extraction (`0.1.0`) of the `shikkanime-core` admin
builder:

- `@ProtoMessage()`, `@ProtoNumber(n)`, `@ProtoOrder(n)` annotations (`lib/src/annotations.dart`)
- `build_runner` schema generator emitting `<model>.proto.dart` (`lib/builder.dart`)
- Baseline `decodeProtobuf(...)` and `decodeCbor(...)` / `normalizeCbor(...)` decoders
- Reusable `pageSchema(element)` envelope helper mirroring `PageDto<T>`
- Benchmark suite comparing JSON, current CBOR/Protobuf, and zero-copy 1-pass prototypes

## Usage

Add `binary_serializable` (and `build_runner`) to your `pubspec.yaml`:

```yaml
dependencies:
  binary_serializable:
    git:
      url: https://github.com/Shikkanime/binary-serializable.git

dev_dependencies:
  build_runner: ^2.16.0
```

Annotate your models matching the Kotlin DTO declaration order:

```dart
import 'package:binary_serializable/binary_serializable.dart';

@ProtoMessage()
@JsonSerializable(createToJson: false)
class AnimeSummaryModel {
  final String id;
  final String title;
  final String normalizedTitle;
  final List<Platform> platforms;
  final int localizationCount;

  // ...
}
```

Use `@ProtoNumber(n)` on **every** field of a class when Dart field order differs from the Kotlin
DTO, and `@ProtoOrder(n)` on **every** wire constant of an enum when Dart enum order differs from
Kotlin. Any `unknown` enum constant is excluded from wire values automatically.

Run code generation:

```bash
dart run build_runner build
```

Decode responses into the existing `fromJson` factories:

```dart
final jsonMap = decodeProtobuf(bytes, animeSummaryModelProtoSchema);
final model = AnimeSummaryModel.fromJson(jsonMap);

final cborMap = decodeCbor(cborBytes) as Map<String, dynamic>;
final modelFromCbor = AnimeSummaryModel.fromJson(cborMap);
```

## Development

```bash
dart pub get
dart run build_runner build
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

Run the decoding benchmark suite:

```bash
dart run benchmark/decoding_benchmark.dart
```

## License

Apache License 2.0 — see [LICENSE](LICENSE).
