import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'fast_date_time.dart';

const bool _isJs = identical(1, 1.0);
const int _two32 = 0x100000000;

/// Zero-dependency streaming RFC 8949 CBOR reader supporting definite- and
/// indefinite-length containers/strings, semantic tags, float16/32/64, and
/// zero-copy sub-item slicing.
class CborReader {
  /// Creates a reader over [_bytes] starting at [offset] up to [end].
  CborReader(this._bytes, [this.offset = 0, int? end])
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

  /// Throws a [FormatException] if fewer than [count] bytes remain.
  void _requireBytes(int count) {
    if (offset + count > end) {
      throw const FormatException('Truncated CBOR input');
    }
  }

  /// Reads and returns the next unsigned byte.
  int _readByte() {
    _requireBytes(1);
    return _bytes[offset++];
  }

  /// Decodes the unsigned argument encoded by CBOR [additional] info bits.
  int _readArg(int additional) {
    if (additional < 24) return additional;
    if (additional == 24) return _readByte();
    if (additional == 25) {
      _requireBytes(2);
      final v = _data.getUint16(offset, Endian.big);
      offset += 2;
      return v;
    }
    if (additional == 26) {
      _requireBytes(4);
      final v = _data.getUint32(offset, Endian.big);
      offset += 4;
      return v;
    }
    if (additional == 27) {
      _requireBytes(8);
      final pos = offset;
      offset += 8;
      if (!_isJs) return _data.getUint64(pos, Endian.big);
      final hi = _data.getUint32(pos, Endian.big);
      final lo = _data.getUint32(pos + 4, Endian.big);
      return hi * _two32 + lo;
    }
    throw FormatException('Invalid CBOR additional info: $additional');
  }

  /// Consumes any leading CBOR semantic tags (major type 6).
  void _unwrapTags() {
    while (offset < end && (_bytes[offset] >> 5) == 6) {
      final add = _readByte() & 0x1f;
      _readArg(add);
    }
  }

  /// Returns `true` if the next item is CBOR `null` (`0xf6`) or `undefined` (`0xf7`).
  bool peekIsNull() {
    final saved = offset;
    _unwrapTags();
    final isNull =
        offset < end && (_bytes[offset] == 0xf6 || _bytes[offset] == 0xf7);
    offset = saved;
    return isNull;
  }

  /// Consumes a CBOR `null` or `undefined` token.
  void readNull() {
    _unwrapTags();
    final b = _readByte();
    if (b != 0xf6 && b != 0xf7) {
      throw FormatException('Expected CBOR null, got 0x${b.toRadixString(16)}');
    }
  }

  /// Reads a CBOR integer (major types 0 and 1).
  int readInt() {
    _unwrapTags();
    final head = _readByte();
    final major = head >> 5;
    final val = _readArg(head & 0x1f);
    if (major == 0) return val;
    if (major == 1) return -1 - val;
    throw FormatException('Expected CBOR integer, got major type $major');
  }

  /// Reads a CBOR floating-point value (float16/32/64) or integer as `double`.
  double readDouble() {
    _unwrapTags();
    final head = _readByte();
    final major = head >> 5;
    final add = head & 0x1f;
    if (major == 0) return _readArg(add).toDouble();
    if (major == 1) return (-1 - _readArg(add)).toDouble();
    if (major == 7) {
      if (add == 25) {
        _requireBytes(2);
        final bits = _data.getUint16(offset, Endian.big);
        offset += 2;
        return _decodeFloat16(bits);
      }
      if (add == 26) {
        _requireBytes(4);
        final v = _data.getFloat32(offset, Endian.big);
        offset += 4;
        return v;
      }
      if (add == 27) {
        _requireBytes(8);
        final v = _data.getFloat64(offset, Endian.big);
        offset += 8;
        return v;
      }
    }
    throw FormatException(
      'Expected CBOR number, got head 0x${head.toRadixString(16)}',
    );
  }

  /// Reads a CBOR boolean (`0xf4` or `0xf5`).
  bool readBool() {
    _unwrapTags();
    final head = _readByte();
    if (head == 0xf5) return true;
    if (head == 0xf4) return false;
    throw FormatException(
      'Expected CBOR bool, got 0x${head.toRadixString(16)}',
    );
  }

  /// Reads a definite- or indefinite-length UTF-8 text string (major type 3).
  String readString() {
    _unwrapTags();
    final head = _readByte();
    final major = head >> 5;
    final add = head & 0x1f;
    if (major != 3) {
      throw FormatException('Expected CBOR string, got major type $major');
    }
    if (add == 31) {
      final buffer = StringBuffer();
      while (true) {
        _requireBytes(1);
        if (_bytes[offset] == 0xff) {
          offset++;
          return buffer.toString();
        }
        buffer.write(readString());
      }
    }
    final len = _readArg(add);
    _requireBytes(len);
    final start = offset;
    offset += len;
    if (len == 0) return '';
    return utf8.decode(Uint8List.sublistView(_bytes, start, offset));
  }

  /// Reads a definite- or indefinite-length byte string (major type 2).
  Uint8List readBytes() {
    _unwrapTags();
    final head = _readByte();
    final major = head >> 5;
    final add = head & 0x1f;
    if (major != 2) {
      throw FormatException('Expected CBOR bytes, got major type $major');
    }
    if (add == 31) {
      final builder = BytesBuilder(copy: false);
      while (true) {
        _requireBytes(1);
        if (_bytes[offset] == 0xff) {
          offset++;
          return builder.takeBytes();
        }
        builder.add(readBytes());
      }
    }
    final len = _readArg(add);
    _requireBytes(len);
    final start = offset;
    offset += len;
    return Uint8List.fromList(Uint8List.sublistView(_bytes, start, offset));
  }

  /// Reads a CBOR `DateTime` encoded as an ISO-8601 string (plain or tag 0) or
  /// epoch-millisecond integer / epoch-second float (plain or tag 1).
  DateTime readDateTime() {
    _unwrapTags();
    _requireBytes(1);
    final major = _bytes[offset] >> 5;
    if (major == 3) return parseFastDateTime(readString());
    if (major == 0 || major == 1) {
      return DateTime.fromMillisecondsSinceEpoch(readInt(), isUtc: true);
    }
    if (major == 7) {
      return DateTime.fromMillisecondsSinceEpoch(
        (readDouble() * 1000).round(),
        isUtc: true,
      );
    }
    throw FormatException('Expected CBOR DateTime, got major type $major');
  }

  /// Reads a map key normalized to a [String] (supports string and scalar keys).
  String readKeyAsString() {
    _unwrapTags();
    _requireBytes(1);
    final major = _bytes[offset] >> 5;
    if (major == 7) {
      if (peekIsNull()) {
        readNull();
        return 'null';
      }
      return readBool().toString();
    }
    return switch (major) {
      3 => readString(),
      0 || 1 => readInt().toString(),
      _ => throw FormatException('Unsupported CBOR map key major type $major'),
    };
  }

  /// Iterates over a definite- or indefinite-length CBOR map, passing each
  /// string-normalized key to [onEntry].
  void readMap(void Function(String key) onEntry) {
    _unwrapTags();
    final head = _readByte();
    final major = head >> 5;
    final add = head & 0x1f;
    if (major != 5) {
      throw FormatException('Expected CBOR map, got major type $major');
    }
    if (add == 31) {
      while (true) {
        _requireBytes(1);
        if (_bytes[offset] == 0xff) {
          offset++;
          return;
        }
        onEntry(readKeyAsString());
      }
    }
    final count = _readArg(add);
    for (var i = 0; i < count; i++) {
      onEntry(readKeyAsString());
    }
  }

  /// Iterates over a CBOR map without key normalization, invoking [onEntry].
  void readTypedMap(void Function() onEntry) {
    _unwrapTags();
    final head = _readByte();
    final major = head >> 5;
    final add = head & 0x1f;
    if (major != 5) {
      throw FormatException('Expected CBOR map, got major type $major');
    }
    if (add == 31) {
      while (true) {
        _requireBytes(1);
        if (_bytes[offset] == 0xff) {
          offset++;
          return;
        }
        onEntry();
      }
    }
    final count = _readArg(add);
    for (var i = 0; i < count; i++) {
      onEntry();
    }
  }

  /// Iterates over a CBOR array, invoking [onElement] for each item.
  void readArray(void Function() onElement) {
    _unwrapTags();
    final head = _readByte();
    final major = head >> 5;
    final add = head & 0x1f;
    if (major != 4) {
      throw FormatException('Expected CBOR array, got major type $major');
    }
    if (add == 31) {
      while (true) {
        _requireBytes(1);
        if (_bytes[offset] == 0xff) {
          offset++;
          return;
        }
        onElement();
      }
    }
    final count = _readArg(add);
    for (var i = 0; i < count; i++) {
      onElement();
    }
  }

  /// Returns a zero-copy slice covering the entire next CBOR data item.
  Uint8List readRawItemView() {
    final start = offset;
    skip();
    return Uint8List.sublistView(_bytes, start, offset);
  }

  /// Skips the next complete CBOR data item, including indefinite containers and tags.
  void skip() {
    final head = _readByte();
    final major = head >> 5;
    final add = head & 0x1f;
    switch (major) {
      case 0:
      case 1:
        _readArg(add);
      case 2:
      case 3:
        _skipBytesOrString(add);
      case 4:
        _skipItems(add, itemsPerEntry: 1);
      case 5:
        _skipItems(add, itemsPerEntry: 2);
      case 6:
        _readArg(add);
        skip();
      case 7:
        _skipSimpleOrFloat(add);
    }
  }

  /// Skips a definite- or indefinite-length byte/text string using [add].
  void _skipBytesOrString(int add) {
    if (add == 31) {
      _skipIndefinite(itemsPerEntry: 1);
      return;
    }
    final len = _readArg(add);
    _requireBytes(len);
    offset += len;
  }

  /// Skips an array or map using [add] and [itemsPerEntry] items per entry.
  void _skipItems(int add, {required int itemsPerEntry}) {
    if (add == 31) {
      _skipIndefinite(itemsPerEntry: itemsPerEntry);
      return;
    }
    final total = _readArg(add) * itemsPerEntry;
    for (var i = 0; i < total; i++) {
      skip();
    }
  }

  /// Skips items until CBOR break (`0xff`), advancing [itemsPerEntry] at a time.
  void _skipIndefinite({required int itemsPerEntry}) {
    while (true) {
      _requireBytes(1);
      if (_bytes[offset] == 0xff) {
        offset++;
        return;
      }
      for (var j = 0; j < itemsPerEntry; j++) {
        skip();
      }
    }
  }

  /// Skips a simple value or floating-point payload described by [add].
  void _skipSimpleOrFloat(int add) {
    final width = switch (add) {
      24 => 1,
      25 => 2,
      26 => 4,
      27 => 8,
      _ => 0,
    };
    if (width == 0) return;
    _requireBytes(width);
    offset += width;
  }

  /// Decodes an IEEE-754 binary16 integer [half] into a `double`.
  static double _decodeFloat16(int half) {
    final sign = (half & 0x8000) != 0 ? -1.0 : 1.0;
    final exp = (half >> 10) & 0x1f;
    final frac = half & 0x03ff;
    if (exp == 0) {
      if (frac == 0) return sign * 0.0;
      return sign * frac * math.pow(2, -24);
    }
    if (exp == 0x1f) {
      return frac == 0 ? sign * double.infinity : double.nan;
    }
    return sign * (1.0 + frac / 1024.0) * math.pow(2, exp - 15);
  }
}

/// Fast zero-dependency RFC 8949 CBOR writer emitting compact definite-length
/// maps and arrays compatible with `kotlinx.serialization` `defaultCbor`.
class CborWriter {
  /// Creates a growing writer with [initialCapacity] bytes.
  CborWriter([int initialCapacity = 128])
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

  /// Writes a CBOR item header for [major] type and unsigned [arg].
  void _writeHead(int major, int arg) {
    final prefix = major << 5;
    if (arg < 24) {
      _ensureCapacity(1);
      _buffer[_length++] = prefix | arg;
    } else if (arg <= 0xff) {
      _ensureCapacity(2);
      _buffer[_length++] = prefix | 24;
      _buffer[_length++] = arg;
    } else if (arg <= 0xffff) {
      _ensureCapacity(3);
      _buffer[_length++] = prefix | 25;
      _data.setUint16(_length, arg, Endian.big);
      _length += 2;
    } else if (arg <= 0xffffffff) {
      _ensureCapacity(5);
      _buffer[_length++] = prefix | 26;
      _data.setUint32(_length, arg, Endian.big);
      _length += 4;
    } else {
      _ensureCapacity(9);
      _buffer[_length++] = prefix | 27;
      if (!_isJs) {
        _data.setUint64(_length, arg, Endian.big);
      } else {
        final lo = arg % _two32;
        final hi = ((arg - lo) / _two32).floor();
        _data.setUint32(_length, hi, Endian.big);
        _data.setUint32(_length + 4, lo, Endian.big);
      }
      _length += 8;
    }
  }

  /// Writes signed integer [value] (major type 0 for `>= 0`, 1 for `< 0`).
  void writeInt(int value) {
    if (value >= 0) {
      _writeHead(0, value);
    } else {
      _writeHead(1, -1 - value);
    }
  }

  /// Writes IEEE-754 float64 [value] (`0xfb`).
  void writeDouble(double value) {
    _ensureCapacity(9);
    _buffer[_length++] = 0xfb;
    _data.setFloat64(_length, value, Endian.big);
    _length += 8;
  }

  /// Writes boolean [value] (`0xf5` for `true`, `0xf4` for `false`).
  void writeBool(bool value) {
    _ensureCapacity(1);
    _buffer[_length++] = value ? 0xf5 : 0xf4;
  }

  /// Writes CBOR `null` (`0xf6`).
  void writeNull() {
    _ensureCapacity(1);
    _buffer[_length++] = 0xf6;
  }

  /// Writes definite-length UTF-8 string [value] (major type 3).
  void writeString(String value) {
    final encoded = utf8.encode(value);
    _writeHead(3, encoded.length);
    _ensureCapacity(encoded.length);
    _buffer.setRange(_length, _length + encoded.length, encoded);
    _length += encoded.length;
  }

  /// Writes definite-length byte string [bytes] (major type 2).
  void writeBytes(List<int> bytes) {
    _writeHead(2, bytes.length);
    _ensureCapacity(bytes.length);
    _buffer.setRange(_length, _length + bytes.length, bytes);
    _length += bytes.length;
  }

  /// Writes [value] formatted as an ISO-8601 string.
  void writeDateTime(DateTime value) {
    writeString(formatFastDateTime(value));
  }

  /// Writes a definite-length array header of [length] elements.
  void writeArrayHeader(int length) {
    _writeHead(4, length);
  }

  /// Writes a definite-length map header of [length] entries.
  void writeMapHeader(int length) {
    _writeHead(5, length);
  }

  /// Appends pre-encoded CBOR [bytes] verbatim.
  void writeRawBytes(Uint8List bytes) {
    _ensureCapacity(bytes.length);
    _buffer.setRange(_length, _length + bytes.length, bytes);
    _length += bytes.length;
  }

  /// Returns a zero-copy view of the written bytes valid until the next write.
  Uint8List toBytesView() => Uint8List.sublistView(_buffer, 0, _length);

  /// Returns a detached [Uint8List] containing all written bytes.
  Uint8List toBytes() => Uint8List.fromList(toBytesView());
}
