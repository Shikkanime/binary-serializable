# Decoding Performance Analysis & Improvement Roadmap

This document analyzes where time is spent when constructing Dart model objects using the
Protobuf and CBOR builder extracted from `shikkanime-core`, documents bugs and missing
features found in the current implementation, and outlines a prioritized improvement roadmap.

## Environment & Methodology

Measured with `dart run benchmark/decoding_benchmark.dart`:

- **Runtime:** Dart VM `3.14.0 (stable)` on `linux_x64`
- **Workloads:**
  - **Small:** 1 `SampleAnimeSummary` (no `DateTime`, 1 enum list, 3 strings, 1 int) — 20,000 iterations
  - **Medium:** 1 `SampleAnimeDetail` (2 `DateTime`, 2 localizations, 2 platforms, 2 images, 3 enums) — 5,000 iterations
  - **Large:** `SamplePagedResult` with 50 `SampleAnimeDetail` — 200 iterations
- **Note on browser targets:** On Flutter Web (`dart2js` / `dart2wasm`), `jsonDecode` delegates to native C++ `JSON.parse`, while Dart-based decoders compile to JS/Wasm. Browser-side relative ratios will differ slightly from Dart VM JIT numbers; re-running under `dart2js` / `dart2wasm` is listed in P2.

## Benchmark Results

### End-to-End Object Construction (`Uint8List` → Dart Model)

#### Small (1 `SampleAnimeSummary`, no `DateTime`)

Sizes: JSON **196 B** | CBOR **176 B** (89.8%) | Protobuf **89 B** (45.4%)

| Pipeline | Mean (µs/op) | Throughput (ops/s) | Ratio vs JSON |
| --- | ---: | ---: | ---: |
| JSON (`utf8.decode` + `jsonDecode` + `fromJson`) | 1.80 | 556,545 | 1.00× |
| CBOR current (`cbor.decode` + `normalizeCbor` + `fromJson`) | 8.05 | 124,288 | 4.48× slower |
| Protobuf current (`decodeProtobuf` + `fromJson`) | 0.99 | 1,008,268 | 0.55× (**1.8× faster**) |
| CBOR direct (1-pass streaming prototype) | 0.67 | 1,503,194 | 0.37× (**2.7× faster**) |
| Protobuf direct (1-pass zero-copy prototype) | 0.24 | 4,126,264 | 0.13× (**7.5× faster**) |

#### Medium (1 `SampleAnimeDetail`, with 2 `DateTime` fields)

Sizes: JSON **883 B** | CBOR **778 B** (88.1%) | Protobuf **490 B** (55.5%)

| Pipeline | Mean (µs/op) | Throughput (ops/s) | Ratio vs JSON |
| --- | ---: | ---: | ---: |
| JSON (`utf8.decode` + `jsonDecode` + `fromJson`) | 19.84 | 50,416 | 1.00× |
| CBOR current (`cbor.decode` + `normalizeCbor` + `fromJson`) | 45.65 | 21,905 | 2.30× slower |
| Protobuf current (`decodeProtobuf` + `fromJson`) | 16.57 | 60,338 | 0.84× (**1.2× faster**) |
| CBOR direct (1-pass streaming prototype) | 15.51 | 64,468 | 0.78× (**1.3× faster**) |
| Protobuf direct (1-pass zero-copy prototype) | 13.35 | 74,899 | 0.67× (**1.5× faster**) |

#### Large (`SamplePagedResult`, 50 `SampleAnimeDetail`, 100 `DateTime` fields)

Sizes: JSON **44,344 B** | CBOR **39,029 B** (88.0%) | Protobuf **24,739 B** (55.8%)

| Pipeline | Mean (µs/op) | Throughput (ops/s) | Ratio vs JSON |
| --- | ---: | ---: | ---: |
| JSON (`utf8.decode` + `jsonDecode` + `fromJson`) | 877.27 | 1,140 | 1.00× |
| CBOR current (`cbor.decode` + `normalizeCbor` + `fromJson`) | 2,345.00 | 426 | 2.67× slower |
| Protobuf current (`decodeProtobuf` + `fromJson`) | 839.78 | 1,191 | 0.96× (**1.04× faster**) |
| CBOR direct (1-pass streaming prototype) | 762.26 | 1,312 | 0.87× (**1.15× faster**) |
| Protobuf direct (1-pass zero-copy prototype) | 668.67 | 1,496 | 0.76× (**1.31× faster**) |

### Micro-Breakdown: Large (50 `SampleAnimeDetail`)

| Stage | Mean (µs/op) | Share of Pipeline |
| --- | ---: | ---: |
| **CBOR** pass 1 (`cbor.decode` via `package:cbor`) | 1,581.12 | **67.4%** |
| **CBOR** pass 2 (`normalizeCbor`) | 98.08 | 4.2% |
| **CBOR** pass 3 (`fromJson`) | 664.98 | 28.4% |
| **Protobuf** pass 1 (`decodeProtobuf` → `Map`) | 167.37 | 20.2% |
| **Protobuf** pass 2 (`fromJson`) | 660.72 | **79.8%** |
| **Protobuf direct** (1-pass zero-copy, with `DateTime.parse`) | 665.45 | 100.0% |
| **Protobuf direct** (1-pass zero-copy, **skipping `DateTime.parse`**) | **44.88** | **6.7%** |
| **CBOR direct** (1-pass streaming, with `DateTime.parse`) | 758.50 | — |

### Byte-Slice Copy Microbenchmark

| Operation | Mean (µs/op) | Throughput | Speedup |
| --- | ---: | ---: | ---: |
| `Uint8List.fromList(bytes.sublist(16, 144))` (current) | 0.08 | 13,157,895 ops/s | 1.00× |
| `Uint8List.sublistView(bytes, 16, 144)` (zero-copy) | 0.02 | 54,347,826 ops/s | **4.0× faster** |

## Where Time Is Spent Today

1. **`DateTime.parse` dominates every format on date-heavy DTOs (~93% of direct Protobuf time!)**
   - On 50 `SampleAnimeDetail` (100 ISO-8601 strings), removing `DateTime.parse` drops direct
     Protobuf decoding from **665.45 µs** down to **44.88 µs** — a **14.8×** difference.
   - `DateTime.parse` uses regex/character-by-character parsing and allocates substring/match
     objects on every timestamp, even for fixed-format ISO-8601 strings from the backend.
   - Passing epoch milliseconds/microseconds (an `int` varint in Protobuf / major type 0 in CBOR)
     or a fast fixed-offset ISO-8601 parser eliminates nearly the entire bottleneck.

2. **`package:cbor` object tree dominates current CBOR (67.4% of total time)**
   - `cbor.decode` materializes a full tree of `CborValue` wrapper objects (`CborString`,
     `CborSmallInt`, `CborMap`, `CborList`, etc.), then converts it to Dart values, then
     `normalizeCbor` recursively rebuilds every `Map` and `List` again, then `fromJson` walks
     every map a third time.
   - A streaming RFC 8949 reader (`_StreamingCborReader`) bypasses `package:cbor` and
     `normalizeCbor` completely, cutting **Large** CBOR from **2,345 µs** to **762 µs (3.1×)**
     and **Small** CBOR from **8.05 µs** to **0.67 µs (12×)**.

3. **Intermediate `Map<String, dynamic>` & `List<dynamic>` bridge (`fromJson` pass)**
   - Current `decodeProtobuf` builds a full `Map<String, dynamic>` pre-populated with defaults for
     every field, then `json_serializable`'s `fromJson` performs a hash lookup per field and
     allocates typed lists again.
   - On `SampleAnimeSummary` (no `DateTime`), direct single-pass Protobuf decoding is **4.1× faster**
     than current `decodeProtobuf + fromJson` (`0.24 µs` vs `0.99 µs`) and **7.5× faster** than JSON.

4. **Enum round-trip (`int` → `String` → linear map scan)**
   - `decodeProtobuf` maps an integer ordinal to a `String` name via `field.enumValues![value]`,
     stores the string in the `Map`, and `json_serializable` calls `$enumDecode(_$EnumMap, e)`
     which scans `enumMap.entries` linearly to recover the Dart enum value.
   - Direct codegen indexes directly with `EnumType.values[ordinal]` (O(1), zero allocation).

5. **Double byte-array copying on every nested message and packed list**
   - `_ProtoReader.readBytes()` calls `_bytes.sublist(...)` (copy #1), and `decodeProtobuf` wraps
     it in `Uint8List.fromList(...)` (copy #2).
   - Passing `(offset, end)` bounds (or `Uint8List.sublistView`) eliminates both copies (4× faster
     in the slice microbenchmark and zero GC pressure).

6. **Per-tag hash lookup & `ProtoKind` dispatch**
   - Every wire tag runs `schema.fields[number]` (hash lookup) and switches on `ProtoKind`.
   - Generated decoders use a direct Dart `switch (key >> 3)` over integer literals.

## Bugs & Gaps Found in the Current Implementation

| Severity | Issue | Impact |
| --- | --- | --- |
| **Bug** | `_defaultValue` returns `0` for `int?` and `false` for `bool?` in `lib/src/protobuf_decoder.dart`. | Absent nullable `int?` / `bool?` fields become non-null `0` / `false` instead of `null`. |
| **Bug** | `_defaultValue` returns `''` for non-nullable `DateTime` fields. | Any Protobuf payload omitting a `DateTime` field throws `FormatException: Invalid date format` inside `DateTime.parse('')`. |
| **Bug** | `_ProtoReader.skip(1)` and `skip(5)` do not check bounds before advancing `_offset`. | Malformed payloads with fixed-64/fixed-32 wire types can jump past `_bytes.length` without throwing cleanly. |
| **Gap** | Missing types in `lib/builder.dart` & decoder: `double` / `float` (wire types 1 & 5), `Map<K, V>`, `Uint8List` (`bytes`). | Models with prices, ratings, coordinates, metadata maps, or raw binary blobs fail codegen. |
| **Gap** | Signed / negative 64-bit varints (10-byte two's complement and ZigZag `sint32`/`sint64`). | `readVarint()` uses `factor *= 128` capped at `0x1000000000000000` and cannot decode negative values. |
| **Gap** | `@JsonKey(name: ...)` is ignored by `lib/builder.dart`. | The `Map` → `fromJson` bridge breaks whenever a JSON key differs from the Dart field name. |
| **Gap** | Decode-only (no `toProtobuf()` / `toCbor()` encoder generation). | Write requests and WebSocket client frames still must fall back to JSON. |
| **Fixed here** | Original builder hardcoded `package:$package/core/network/protobuf_decoder.dart`. | Extracted package now imports `package:binary_serializable/binary_serializable.dart`. |

## Prioritized Improvement Roadmap

### P0 — High Impact & Correctness
1. **Generate direct single-pass decoders (`_$ModelFromProtobuf` & `_$ModelFromCbor`)**
   - Emit `switch (fieldNumber)` for Protobuf with an offset/end zero-copy reader and direct
     `Enum.values[ordinal]` lookup.
   - Emit a streaming RFC 8949 reader for CBOR, eliminating both `package:cbor` and `normalizeCbor`
     at runtime.
   - Keep `decodeProtobuf` / `decodeCbor` only as legacy/debug fallbacks.
2. **Optimize `DateTime` decoding**
   - Either negotiate epoch-ms integers on binary transports (with `@ProtoTimestamp` / `@CborTimestamp`)
     or add a zero-allocation fixed-offset ISO-8601 parser before falling back to `DateTime.parse`.
   - On date-heavy payloads this yields an order-of-magnitude speedup (up to **14.8×** measured on
     the Large Protobuf workload).
3. **Fix correctness bugs & add missing scalar/collection types**
   - Return `null` for nullable `int?` / `bool?` defaults.
   - Add bounds checks in `skip(1)` and `skip(5)`.
   - Support `double` (wire types 1 & 5), `Uint8List`, `Map<K, V>`, and signed/negative varints
     (with JS 53-bit safety considerations for Dart Web).

### P1 — Packaging & Bidirectional Support
4. **Split into two packages** (mirroring `json_annotation` + `json_serializable`):
   - `binary_annotation`: lightweight runtime dependency (annotations + zero-copy readers/writers,
     **no** `analyzer`, `build`, `source_gen`, or `cbor` dependencies).
   - `binary_serializable`: `dev_dependency` code generator.
5. **Generate encoders (`toProtobuf()` & `toCbor()`)**
   - Enables bidirectional Protobuf/CBOR over HTTP mutations and WebSockets.
   - Automatically matches `kotlinx.serialization`'s field ordering and definite-length CBOR maps.

### P2 — Ergonomics & Web Verification
6. **Generic envelope support (`genericArgumentFactories`)** so `PagedResult<T>` is generated cleanly
   instead of hand-written `pageSchema(element)`.
7. **`@JsonKey` interop** and optional `SharedPartBuilder` (`part 'model.g.dart'`) to reduce extra
   `*.proto.dart` files and keep imports tidy.
8. **Browser benchmarks (`dart2js` & `dart2wasm`)** comparing direct Protobuf, direct CBOR, and
   native `JSON.parse` on Flutter Web to validate real browser frame budgets.
