# Decoding & Encoding Performance Analysis

This document records the measured before/after benchmarks of the refactored two-package
`binary_annotation` + `binary_serializable` workspace across **three runtimes**:
**Dart VM JIT**, **Dart Native AOT**, and **V8 JavaScript (`dart2js -O2`, Flutter Web target)**.

## Roadmap Status (v0.2.0)

All items from the initial roadmap have been implemented:

- **P0 — Direct single-pass zero-copy code generation:** `BinarySerializableGenerator` emits
  `_$ModelFromProtobuf` / `_$ModelReadProtobuf` (with `Uint8List.sublistView`, `switch (fieldNumber)`,
  and direct O(1) enum ordinal switches) and `_$ModelFromCbor` / `_$ModelReadCbor` (zero-dependency
  streaming RFC 8949 reader supporting definite- and indefinite-length containers and tags).
- **P0 — Fast `DateTime` parsing:** `parseFastDateTime` replaces regex-heavy `DateTime.parse` for
  standard ISO-8601 strings produced by Kotlin, falling back to `DateTime.parse` on non-standard
  inputs.
- **P0 — Bug fixes & full type coverage:** fixed nullable `int?`/`bool?`/`double?`/`Uint8List?`
  defaults in legacy `decodeProtobuf`; added bounds checks to `skip(1)`/`skip(5)`; added support for
  `double` (float64/float32), `Uint8List`, `Map<K, V>`, negative 10-byte two's-complement varints,
  `@ProtoSigned()` ZigZag, `@ProtoFixed()` fixed64, and explicit `FormatException` for missing
  required nested `@BinarySerializable` fields.
- **P1 — Two-package Pub Workspace split:**
  - `packages/binary_annotation`: **zero runtime dependencies** (annotations, wire readers/writers,
    fast `DateTime`, fixed legacy `decodeProtobuf`/`pageSchema`).
  - `packages/binary_serializable`: `dev_dependency` code generator (`SharedPartBuilder` emitting
    into `*.g.dart` alongside `json_serializable`, plus legacy `proto_schemas` builder).
- **P1 — Bidirectional encoders:** generates `_$ModelToProtobuf` and `_$ModelToCbor` (compact
  definite-length maps matching `kotlinx.serialization`'s `defaultCbor`).
- **P2 — Generics, `@JsonKey` interop, and Web/V8 benchmarks:** `genericArgumentFactories: true`
  (tested with `SamplePagedResult<T>`), `@BinaryField(name:)` / `@JsonKey(name:)` wire key
  resolution, cross-file nested `@BinarySerializable` models, and pure-Dart benchmarks executed on
  VM JIT, Native AOT, and `dart2js -O2` (Node V8).

## Multi-Runtime Benchmark Results (`v0.2.0`)

Measured with `packages/binary_serializable/benchmark/decoding_benchmark.dart` on `linux_x64`
(Dart SDK `3.14.0`, Node.js `v24.13.0` / V8).

**Payload sizes:**

| Workload | JSON | CBOR (definite) | Protobuf |
| --- | ---: | ---: | ---: |
| Small (1 `SampleAnimeSummary`, no `DateTime`) | 196 B | 176 B (89.8%) | **89 B (45.4%)** |
| Medium (1 `SampleAnimeDetail`, 2 `DateTime`) | 883 B | 773 B (87.5%) | **490 B (55.5%)** |
| Large (50 `SampleAnimeDetail`, 100 `DateTime`) | 44,344 B | 38,779 B (87.5%) | **24,739 B (55.8%)** |

### 1. Dart VM JIT

| Workload / Pipeline | Mean (µs/op) | Throughput (ops/s) | vs JSON |
| --- | ---: | ---: | ---: |
| **DECODE Small** — JSON (`utf8+jsonDecode+fromJson`) | 1.85 | 541,257 | 1.00× |
| **DECODE Small** — CBOR legacy (`package:cbor+normalize+fromJson`) | 7.72 | 129,514 | 4.18× slower |
| **DECODE Small** — Protobuf legacy (`decodeProtobuf+fromJson`) | 1.06 | 944,421 | 0.57× |
| **DECODE Small** — CBOR generated (1-pass streaming) | 0.75 | 1,330,141 | **0.41× (2.5× faster)** |
| **DECODE Small** — Protobuf generated (1-pass zero-copy) | **0.35** | **2,846,165** | **0.19× (5.3× faster)** |
| **DECODE Medium** — JSON | 20.21 | 49,487 | 1.00× |
| **DECODE Medium** — CBOR legacy | 43.29 | 23,102 | 2.14× slower |
| **DECODE Medium** — Protobuf legacy | 16.18 | 61,788 | 0.80× |
| **DECODE Medium** — CBOR generated | 14.84 | 67,381 | **0.73× (1.4× faster)** |
| **DECODE Medium** — Protobuf generated | **12.21** | **81,909** | **0.60× (1.7× faster)** |
| **DECODE Large** — JSON | 899.47 | 1,112 | 1.00× |
| **DECODE Large** — CBOR legacy | 2,226.53 | 449 | 2.48× slower |
| **DECODE Large** — Protobuf legacy | 817.09 | 1,224 | 0.91× |
| **DECODE Large** — CBOR generated | 736.44 | 1,358 | **0.82× (1.2× faster)** |
| **DECODE Large** — Protobuf generated | **593.72** | **1,684** | **0.66× (1.5× faster)** |
| **ENCODE Large** — JSON (`toJson+jsonEncode+utf8`) | 369.27 | 2,708 | 1.00× |
| **ENCODE Large** — CBOR generated (`toCbor`) | 242.62 | 4,122 | **0.66× (1.5× faster)** |
| **ENCODE Large** — Protobuf generated (`toProtobuf`) | **140.29** | **7,128** | **0.38× (2.6× faster)** |

### 2. Dart Native AOT (`dart compile exe`)

| Workload / Pipeline | Mean (µs/op) | Throughput (ops/s) | vs JSON |
| --- | ---: | ---: | ---: |
| **DECODE Small** — JSON | 0.97 | 1,030,609 | 1.00× |
| **DECODE Small** — CBOR legacy | 7.96 | 125,616 | 8.20× slower |
| **DECODE Small** — Protobuf legacy | 0.73 | 1,364,629 | 0.76× |
| **DECODE Small** — CBOR generated | 0.61 | 1,641,767 | **0.63× (1.6× faster)** |
| **DECODE Small** — Protobuf generated | **0.18** | **5,555,556** | **0.19× (5.4× faster)** |
| **DECODE Medium** — JSON | 17.83 | 56,096 | 1.00× |
| **DECODE Medium** — CBOR legacy | 49.65 | 20,139 | 2.79× slower |
| **DECODE Medium** — Protobuf legacy | 16.36 | 61,128 | 0.92× |
| **DECODE Medium** — CBOR generated | 14.22 | 70,304 | **0.80× (1.3× faster)** |
| **DECODE Medium** — Protobuf generated | **11.87** | **84,215** | **0.67× (1.5× faster)** |
| **DECODE Large** — JSON | 874.03 | 1,144 | 1.00× |
| **DECODE Large** — CBOR legacy | 2,487.57 | 402 | 2.85× slower |
| **DECODE Large** — Protobuf legacy | 805.52 | 1,241 | 0.92× |
| **DECODE Large** — CBOR generated | 724.73 | 1,380 | **0.83× (1.2× faster)** |
| **DECODE Large** — Protobuf generated | **593.45** | **1,685** | **0.68× (1.5× faster)** |
| **ENCODE Large** — JSON | 465.18 | 2,150 | 1.00× |
| **ENCODE Large** — CBOR generated | 217.14 | 4,605 | **0.47× (2.1× faster)** |
| **ENCODE Large** — Protobuf generated | **142.56** | **7,014** | **0.31× (3.3× faster)** |

### 3. V8 JavaScript (`dart compile js -O2` — Flutter Web target)

Compiled to **215 KB** JS (`dart2js -O2`).

| Workload / Pipeline | Mean (µs/op) | Throughput (ops/s) | vs JSON |
| --- | ---: | ---: | ---: |
| **DECODE Small** — JSON (`utf8+JSON.parse+fromJson`) | 2.20 | 454,545 | 1.00× |
| **DECODE Small** — CBOR legacy (`package:cbor+normalize+fromJson`) | 29.60 | 33,784 | **13.45× slower** |
| **DECODE Small** — Protobuf legacy (`decodeProtobuf+fromJson`) | 2.65 | 377,358 | 1.20× slower |
| **DECODE Small** — CBOR generated (1-pass streaming) | 2.75 | 363,636 | 1.25× slower (**10.8× vs legacy**) |
| **DECODE Small** — Protobuf generated (1-pass zero-copy) | **0.90** | **1,111,111** | **0.41× (2.4× faster than JSON.parse!)** |
| **DECODE Medium** — JSON | 11.80 | 84,746 | 1.00× |
| **DECODE Medium** — CBOR legacy | 139.00 | 7,194 | **11.78× slower** |
| **DECODE Medium** — Protobuf legacy | 15.40 | 64,935 | 1.31× slower |
| **DECODE Medium** — CBOR generated | 13.80 | 72,464 | 1.17× slower (**10.1× vs legacy**) |
| **DECODE Medium** — Protobuf generated | **4.80** | **208,333** | **0.41× (2.5× faster than JSON.parse!)** |
| **DECODE Large** — JSON | 545.00 | 1,835 | 1.00× |
| **DECODE Large** — CBOR legacy | 6,925.00 | 144 | **12.71× slower** |
| **DECODE Large** — Protobuf legacy | 775.00 | 1,290 | 1.42× slower |
| **DECODE Large** — CBOR generated | 715.00 | 1,399 | 1.31× slower (**9.7× vs legacy**) |
| **DECODE Large** — Protobuf generated | **240.00** | **4,167** | **0.44× (2.3× faster than JSON.parse!)** |
| **ENCODE Large** — JSON | **755.00** | **1,325** | 1.00× |
| **ENCODE Large** — CBOR generated | 1,725.00 | 580 | 2.28× slower |
| **ENCODE Large** — Protobuf generated | 1,025.00 | 976 | 1.36× slower |

## Key Takeaways

1. **Generated Protobuf beats even native V8 `JSON.parse` across every workload** (**2.3×–2.5× faster** on `dart2js -O2`, **1.5×–5.4× faster** on Dart VM/AOT) while cutting wire payload size by **44–55%**.
2. **Generated streaming CBOR removes `package:cbor` and `normalizeCbor` completely**, making CBOR **9.7×–10.8× faster** on V8 JS (`6,925 µs` → `715 µs` on Large) and **3.0×–13.0× faster** on Dart VM/AOT.
3. **Remaining VM/AOT bottleneck on date-heavy DTOs is `DateTime` construction from ISO-8601 strings** (notice `dart2js` finished Large Protobuf in `240 µs` vs `593 µs` on Dart VM/AOT because V8 optimizes `Date` creation differently). Switching backend binary payloads to epoch-millisecond integers would bring VM/AOT Large Protobuf down below ~50 µs as well.
4. **On `dart2js`, encoding (`toProtobuf`/`toCbor`) is slightly slower than `JSON.stringify`** (1.36× / 2.28× on Large) due to per-byte `Uint8List` writes and `utf8.encode` allocations; for typical small write requests this is negligible, and using `TextEncoder` on Web could close that gap if needed.
