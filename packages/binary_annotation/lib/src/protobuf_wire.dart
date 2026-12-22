import 'dart:convert';
import 'dart:typed_data';

import 'fast_date_time.dart';

const bool _isJs = identical(1, 1.0);
const int _two32 = 0x100000000;

/// Zero-copy streaming Protobuf wire reader supporting full varints (including
/// 10-byte negative two's-complement), ZigZag `sint`, fixed32/fixed64,
/// float32/float64, UTF-8 strings, raw bytes, and fast ISO-8601 `DateTime`.
class ProtobufReader {
  /// Creates a reader over [_bytes] starting at [offset] up to [end].
  ProtobufReader(this._bytes, [this.offset = 0, int? end])
    : end = end ?? _bytes.length;

  final Uint8List _bytes;

  /// Current read cursor inside [_bytes].
  int offset;

  /// Exclusive upper bound for reading within [_bytes].
  final int end;
  ByteData? _byteData;

  /// Lazily created [ByteData] view over [_bytes].
  ByteData get _data => _byteData ??= ByteData.sublistView(_bytes);

  /// Whether the reader cursor has reached [end].
  bool get isAtEnd => offset >= end;

  /// Reads one unsigned/signed base-128 varint.
  int readVarint() {
    if (offset >= end) {
      throw const FormatException('Truncated protobuf varint');
    }
    final first = _bytes[offset++];
    if (first < 0x80) return first;

    if (!_isJs) {
      var result = first & 0x7f;
      var shift = 7;
      while (true) {
        if (offset >= end) {
          throw const FormatException('Truncated protobuf varint');
        }
        final b = _bytes[offset++];
        result |= (b & 0x7f) << shift;
        if (b < 0x80) return result;
        shift += 7;
        if (shift > 63) {
          throw const FormatException('Protobuf varint is too long');
        }
      }
    }

    return _readVarintJs(first);
  }

  /// Reads a varint starting from [first] on JS runtimes without 64-bit shifts.
  int _readVarintJs(int first) {
    // Accumulate into two unsigned 32-bit halves to preserve precision on JS.
    var lo = first & 0x7f;
    var hi = 0;
    var shift = 7;
    while (true) {
      if (offset >= end) {
        throw const FormatException('Truncated protobuf varint');
      }
      final b = _bytes[offset++];
      final bits = b & 0x7f;
      if (shift < 28) {
        lo |= bits << shift;
      } else if (shift == 28) {
        lo |= (bits & 0x0f) << 28;
        hi = bits >> 4;
      } else {
        hi |= bits << (shift - 32);
      }
      if (b < 0x80) {
        final uLo = lo.toUnsigned(32);
        final uHi = hi.toUnsigned(32);
        if ((uHi & 0x80000000) != 0) {
          final invLo = (~uLo).toUnsigned(32);
          final invHi = (~uHi).toUnsigned(32);
          return -(invHi * _two32 + invLo + 1);
        }
        return uHi * _two32 + uLo;
      }
      shift += 7;
      if (shift > 63) {
        throw const FormatException('Protobuf varint is too long');
      }
    }
  }

  /// Reads one ZigZag-encoded signed varint (`sint32` / `sint64`).
  int readZigZagInt() {
    final v = readVarint();
    if (!_isJs) {
      return (v >>> 1) ^ -(v & 1);
    }
    if (v >= 0 && v < 0x20000000000000) {
      return (v % 2 == 0) ? (v ~/ 2) : -((v + 1) ~/ 2);
    }
    return v;
  }

  /// Reads a little-endian 64-bit integer (`fixed64` / `sfixed64`).
  int readFixed64() {
    _requireBytes(8);
    final pos = offset;
    offset += 8;
    if (!_isJs) {
      return _data.getInt64(pos, Endian.little);
    }
    final lo = _data.getUint32(pos, Endian.little);
    final hi = _data.getInt32(pos + 4, Endian.little);
    return hi * _two32 + lo;
  }

  /// Reads a little-endian 32-bit integer (`fixed32` / `sfixed32`).
  int readFixed32() {
    _requireBytes(4);
    final value = _data.getUint32(offset, Endian.little);
    offset += 4;
    return value;
  }

  /// Reads a little-endian IEEE-754 64-bit floating-point number.
  double readDouble() {
    _requireBytes(8);
    final value = _data.getFloat64(offset, Endian.little);
    offset += 8;
    return value;
  }

  /// Reads a little-endian IEEE-754 32-bit floating-point number.
  double readFloat() {
    _requireBytes(4);
    final value = _data.getFloat32(offset, Endian.little);
    offset += 4;
    return value;
  }

  /// Reads a varint-encoded boolean.
  bool readBool() => readVarint() != 0;

  /// Reads a length-delimited UTF-8 string using a zero-copy byte view.
  String readString() {
    final len = readVarint();
    if (len < 0) throw const FormatException('Negative protobuf length');
    _requireBytes(len);
    final start = offset;
    offset += len;
    if (len == 0) return '';
    return utf8.decode(Uint8List.sublistView(_bytes, start, offset));
  }

  /// Reads a length-delimited byte slice as a zero-copy view over the input buffer.
  Uint8List readBytesView() {
    final len = readVarint();
    if (len < 0) throw const FormatException('Negative protobuf length');
    _requireBytes(len);
    final start = offset;
    offset += len;
    return Uint8List.sublistView(_bytes, start, offset);
  }

  /// Reads a length-delimited byte field into a detached [Uint8List].
  Uint8List readBytes() {
    final len = readVarint();
    if (len < 0) throw const FormatException('Negative protobuf length');
    _requireBytes(len);
    final start = offset;
    offset += len;
    return Uint8List.fromList(Uint8List.sublistView(_bytes, start, offset));
  }

  /// Reads a length-delimited ISO-8601 timestamp using [parseFastDateTime].
  DateTime readDateTime() => parseFastDateTime(readString());

  /// Reads a length-delimited sub-message byte count and returns its end offset.
  int pushLimit() {
    final len = readVarint();
    if (len < 0) throw const FormatException('Negative protobuf length');
    _requireBytes(len);
    return offset + len;
  }

  /// Skips the field payload encoded with [wireType].
  void skip(int wireType) {
    switch (wireType) {
      case 0:
        readVarint();
      case 1:
        _requireBytes(8);
        offset += 8;
      case 2:
        final len = readVarint();
        if (len < 0) throw const FormatException('Negative protobuf length');
        _requireBytes(len);
        offset += len;
      case 5:
        _requireBytes(4);
        offset += 4;
      default:
        throw FormatException('Unsupported protobuf wire type $wireType');
    }
  }

  /// Throws a [FormatException] if fewer than [count] bytes remain.
  void _requireBytes(int count) {
    if (offset + count > end) {
      throw const FormatException('Truncated protobuf field');
    }
  }
}

/// Fast growing Protobuf wire writer matching `kotlinx.serialization` conventions.
class ProtobufWriter {
  /// Creates a growing writer with [initialCapacity] bytes.
  ProtobufWriter([int initialCapacity = 128])
    : _buffer = Uint8List(initialCapacity);

  Uint8List _buffer;
  ByteData? _byteData;
  int _length = 0;

  /// Lazily created [ByteData] view over [_buffer].
  ByteData get _data => _byteData ??= ByteData.sublistView(_buffer);

  /// Grows [_buffer] if appending [extra] bytes would exceed its capacity.
  void _ensureCapacity(int extra) {
    final needed = _length + extra;
    if (needed <= _buffer.length) return;
    var nextSize = _buffer.length * 2;
    while (nextSize < needed) {
      nextSize *= 2;
    }
    final next = Uint8List(nextSize)..setRange(0, _length, _buffer);
    _buffer = next;
    _byteData = null;
  }

  /// Appends a single [byte] to [_buffer].
  void _writeByte(int byte) {
    _ensureCapacity(1);
    _buffer[_length++] = byte;
  }

  /// Writes a field tag combining [fieldNumber] and [wireType].
  void writeTag(int fieldNumber, int wireType) {
    writeVarint((fieldNumber << 3) | wireType);
  }

  /// Writes base-128 varint [value] (negative ints use 10-byte two's complement).
  void writeVarint(int value) {
    if (value >= 0 && value < 0x80) {
      _writeByte(value);
      return;
    }

    if (!_isJs) {
      var v = value;
      while ((v & ~0x7f) != 0) {
        _writeByte((v & 0x7f) | 0x80);
        v >>>= 7;
      }
      _writeByte(v & 0x7f);
      return;
    }

    _writeVarintJs(value);
  }

  /// Encodes varint [value] on JS runtimes without 64-bit bitwise shifts.
  void _writeVarintJs(int value) {
    if (value >= 0) {
      var v = value;
      while (v >= 0x80) {
        _writeByte((v % 128) | 0x80);
        v = (v / 128).floor();
      }
      _writeByte(v);
      return;
    }

    // Two's complement 64-bit split for negative JS numbers.
    final mag = -value;
    final magLo = (mag % _two32).floor();
    final magHi = (mag / _two32).floor();
    var lo = (0x100000000 - magLo) % _two32;
    final borrow = magLo == 0 ? 0 : 1;
    var hi = (0xffffffff - magHi - borrow + 1).toUnsigned(32);

    var bitPos = 0;
    while (bitPos < 64) {
      int chunk;
      if (bitPos < 28) {
        chunk = (lo >>> bitPos) & 0x7f;
      } else if (bitPos == 28) {
        chunk = ((lo >>> 28) | ((hi & 0x07) << 4)) & 0x7f;
      } else {
        chunk = (hi >>> (bitPos - 32)) & 0x7f;
      }
      bitPos += 7;
      if (bitPos < 64) {
        _writeByte(chunk | 0x80);
      } else {
        _writeByte(chunk & 0x01);
      }
    }
  }

  /// Writes ZigZag-encoded signed varint [value] (`sint32` / `sint64`).
  void writeZigZagInt(int value) {
    if (!_isJs) {
      writeVarint((value << 1) ^ (value >> 63));
      return;
    }
    writeVarint(value >= 0 ? value * 2 : (-value) * 2 - 1);
  }

  /// Writes little-endian 64-bit integer [value] (`fixed64`).
  void writeFixed64(int value) {
    _ensureCapacity(8);
    if (!_isJs) {
      _data.setInt64(_length, value, Endian.little);
    } else {
      final lo = value % _two32;
      final hi = ((value - lo) / _two32).floor();
      _data.setUint32(_length, lo.toUnsigned(32), Endian.little);
      _data.setInt32(_length + 4, hi, Endian.little);
    }
    _length += 8;
  }

  /// Writes varint integer [value] tagged with [fieldNumber].
  void writeInt(int fieldNumber, int value) {
    writeTag(fieldNumber, 0);
    writeVarint(value);
  }

  /// Writes ZigZag signed integer [value] tagged with [fieldNumber].
  void writeSignedInt(int fieldNumber, int value) {
    writeTag(fieldNumber, 0);
    writeZigZagInt(value);
  }

  /// Writes fixed64 integer [value] tagged with [fieldNumber].
  void writeFixedInt(int fieldNumber, int value) {
    writeTag(fieldNumber, 1);
    writeFixed64(value);
  }

  /// Writes IEEE-754 float64 [value] tagged with [fieldNumber].
  void writeDouble(int fieldNumber, double value) {
    writeTag(fieldNumber, 1);
    _ensureCapacity(8);
    _data.setFloat64(_length, value, Endian.little);
    _length += 8;
  }

  /// Writes boolean [value] tagged with [fieldNumber].
  void writeBool(int fieldNumber, bool value) {
    writeTag(fieldNumber, 0);
    _writeByte(value ? 1 : 0);
  }

  /// Writes UTF-8 string [value] tagged with [fieldNumber].
  void writeString(int fieldNumber, String value) {
    final encoded = utf8.encode(value);
    writeBytes(fieldNumber, encoded);
  }

  /// Writes raw [bytes] tagged with [fieldNumber].
  void writeBytes(int fieldNumber, List<int> bytes) {
    writeTag(fieldNumber, 2);
    writeVarint(bytes.length);
    _ensureCapacity(bytes.length);
    _buffer.setRange(_length, _length + bytes.length, bytes);
    _length += bytes.length;
  }

  /// Writes ISO-8601 [value] tagged with [fieldNumber].
  void writeDateTime(int fieldNumber, DateTime value) {
    writeString(fieldNumber, formatFastDateTime(value));
  }

  /// Writes a nested message for [fieldNumber] encoded by [encode].
  void writeNested(
    int fieldNumber,
    void Function(ProtobufWriter nested) encode,
  ) {
    final nested = ProtobufWriter(64);
    encode(nested);
    writeBytes(fieldNumber, nested.toBytesView());
  }

  /// Writes pre-encoded nested message [bytes] tagged with [fieldNumber].
  void writeRawMessage(int fieldNumber, Uint8List bytes) {
    writeBytes(fieldNumber, bytes);
  }

  /// Returns a zero-copy view of the written bytes valid until the next write.
  Uint8List toBytesView() => Uint8List.sublistView(_buffer, 0, _length);

  /// Returns a detached [Uint8List] containing all written bytes.
  Uint8List toBytes() => Uint8List.fromList(toBytesView());
}
