//
//    Copyright (c) 2026 Joel Winarske
//
//    Licensed under the Apache License, Version 2.0 (the "License");
//    you may not use this file except in compliance with the License.
//    You may obtain a copy of the License at
//
//        http://www.apache.org/licenses/LICENSE-2.0
//
//    Unless required by applicable law or agreed to in writing, software
//    distributed under the License is distributed on an "AS IS" BASIS,
//    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//    See the License for the specific language governing permissions and
//    limitations under the License.
//

// tlv.dart — TLV type system mirrored in Dart.
//
// The C++ bridge decodes Matter TLV into typed Dart objects. This file
// provides the TLV encoder for writing attribute values back to devices.

import 'dart:typed_data';

/// TLV element type tags matching the Matter specification.
abstract final class TlvType {
  static const int signedInt = 0x00;
  static const int unsignedInt = 0x04;
  static const int boolean = 0x08;
  static const int floatingPoint = 0x0A;
  static const int utf8String = 0x0C;
  static const int octetString = 0x10;
  static const int nullType = 0x14;
  static const int structure = 0x15;
  static const int array = 0x16;
  static const int list = 0x17;
  static const int endOfContainer = 0x18;
}

/// Encodes Dart values into Matter TLV format for attribute writes.
class TlvEncoder {
  final _buffer = BytesBuilder();

  /// Encode a Dart value to TLV bytes.
  ///
  /// Supported types: bool, int, double, String, Uint8List, null,
  /// List, and Map<String, Object?>.
  static Uint8List encode(Object? value) {
    final encoder = TlvEncoder();
    encoder._encodeValue(value);
    return encoder._buffer.toBytes();
  }

  void _encodeValue(Object? value) {
    switch (value) {
      case null:
        _buffer.addByte(TlvType.nullType);
      case bool b:
        _buffer.addByte(TlvType.boolean | (b ? 1 : 0));
      case int i:
        _encodeInt(i);
      case double d:
        _encodeDouble(d);
      case String s:
        _encodeString(s);
      case Uint8List bytes:
        _encodeOctetString(bytes);
      case List<Object?> list:
        _encodeArray(list);
      case Map<String, Object?> map:
        _encodeStruct(map);
      default:
        throw ArgumentError('Unsupported TLV value type: ${value.runtimeType}');
    }
  }

  void _encodeInt(int value) {
    if (value >= 0) {
      if (value <= 0xFF) {
        _buffer.addByte(TlvType.unsignedInt); // 1-byte unsigned
        _buffer.addByte(value);
      } else if (value <= 0xFFFF) {
        _buffer.addByte(TlvType.unsignedInt | 0x01); // 2-byte unsigned
        final bd = ByteData(2)..setUint16(0, value, Endian.little);
        _buffer.add(bd.buffer.asUint8List());
      } else if (value <= 0xFFFFFFFF) {
        _buffer.addByte(TlvType.unsignedInt | 0x02); // 4-byte unsigned
        final bd = ByteData(4)..setUint32(0, value, Endian.little);
        _buffer.add(bd.buffer.asUint8List());
      } else {
        _buffer.addByte(TlvType.unsignedInt | 0x03); // 8-byte unsigned
        final bd = ByteData(8)..setUint64(0, value, Endian.little);
        _buffer.add(bd.buffer.asUint8List());
      }
    } else {
      if (value >= -128) {
        _buffer.addByte(TlvType.signedInt); // 1-byte signed
        _buffer.addByte(value & 0xFF);
      } else if (value >= -32768) {
        _buffer.addByte(TlvType.signedInt | 0x01); // 2-byte signed
        final bd = ByteData(2)..setInt16(0, value, Endian.little);
        _buffer.add(bd.buffer.asUint8List());
      } else if (value >= -2147483648) {
        _buffer.addByte(TlvType.signedInt | 0x02); // 4-byte signed
        final bd = ByteData(4)..setInt32(0, value, Endian.little);
        _buffer.add(bd.buffer.asUint8List());
      } else {
        _buffer.addByte(TlvType.signedInt | 0x03); // 8-byte signed
        final bd = ByteData(8)..setInt64(0, value, Endian.little);
        _buffer.add(bd.buffer.asUint8List());
      }
    }
  }

  void _encodeDouble(double value) {
    // Use float32 if it round-trips, otherwise float64
    final f32 = ByteData(4)..setFloat32(0, value, Endian.little);
    if (f32.getFloat32(0, Endian.little) == value) {
      _buffer.addByte(TlvType.floatingPoint); // float32
      _buffer.add(f32.buffer.asUint8List());
    } else {
      _buffer.addByte(TlvType.floatingPoint | 0x01); // float64
      final bd = ByteData(8)..setFloat64(0, value, Endian.little);
      _buffer.add(bd.buffer.asUint8List());
    }
  }

  void _encodeString(String value) {
    final bytes = Uint8List.fromList(value.codeUnits);
    if (bytes.length <= 0xFF) {
      _buffer.addByte(TlvType.utf8String); // 1-byte length
      _buffer.addByte(bytes.length);
    } else {
      _buffer.addByte(TlvType.utf8String | 0x01); // 2-byte length
      final bd = ByteData(2)..setUint16(0, bytes.length, Endian.little);
      _buffer.add(bd.buffer.asUint8List());
    }
    _buffer.add(bytes);
  }

  void _encodeOctetString(Uint8List value) {
    if (value.length <= 0xFF) {
      _buffer.addByte(TlvType.octetString);
      _buffer.addByte(value.length);
    } else {
      _buffer.addByte(TlvType.octetString | 0x01);
      final bd = ByteData(2)..setUint16(0, value.length, Endian.little);
      _buffer.add(bd.buffer.asUint8List());
    }
    _buffer.add(value);
  }

  void _encodeArray(List<Object?> values) {
    _buffer.addByte(TlvType.array);
    for (final v in values) {
      _encodeValue(v);
    }
    _buffer.addByte(TlvType.endOfContainer);
  }

  void _encodeStruct(Map<String, Object?> fields) {
    _buffer.addByte(TlvType.structure);
    var tag = 0;
    for (final entry in fields.entries) {
      // Context-specific tag (1 byte)
      _buffer.addByte(0x20 | (tag & 0x1F));
      tag++;
      _encodeValue(entry.value);
    }
    _buffer.addByte(TlvType.endOfContainer);
  }
}

/// Decodes TLV bytes back to Dart values.
class TlvDecoder {
  /// Decode TLV bytes to a Dart value.
  static Object? decode(Uint8List data) {
    if (data.isEmpty) return null;
    var offset = 0;
    return _decodeValue(data, offset).$1;
  }

  static (Object?, int) _decodeValue(Uint8List data, int offset) {
    if (offset >= data.length) return (null, offset);

    final control = data[offset++];
    final type = control & 0x1F;

    // Skip tag
    final tagControl = (control >> 5) & 0x07;
    offset += switch (tagControl) {
      0 => 0,
      1 => 1,
      2 => 2,
      3 => 4,
      4 => 2,
      5 => 4,
      6 => 6,
      7 => 8,
      _ => 0,
    };

    switch (type) {
      case TlvType.boolean:
      case TlvType.boolean | 0x01:
        return ((control & 0x01) != 0, offset);

      case TlvType.signedInt:
      case TlvType.signedInt | 0x01:
      case TlvType.signedInt | 0x02:
      case TlvType.signedInt | 0x03:
        final width = 1 << (control & 0x03);
        final bd = ByteData.sublistView(data, offset, offset + width);
        final val = switch (width) {
          1 => bd.getInt8(0),
          2 => bd.getInt16(0, Endian.little),
          4 => bd.getInt32(0, Endian.little),
          8 => bd.getInt64(0, Endian.little),
          _ => 0,
        };
        return (val, offset + width);

      case TlvType.unsignedInt:
      case TlvType.unsignedInt | 0x01:
      case TlvType.unsignedInt | 0x02:
      case TlvType.unsignedInt | 0x03:
        final width = 1 << (control & 0x03);
        final bd = ByteData.sublistView(data, offset, offset + width);
        final val = switch (width) {
          1 => bd.getUint8(0),
          2 => bd.getUint16(0, Endian.little),
          4 => bd.getUint32(0, Endian.little),
          8 => bd.getUint64(0, Endian.little),
          _ => 0,
        };
        return (val, offset + width);

      case TlvType.floatingPoint:
        final bd = ByteData.sublistView(data, offset, offset + 4);
        return (bd.getFloat32(0, Endian.little), offset + 4);

      case TlvType.floatingPoint | 0x01:
        final bd = ByteData.sublistView(data, offset, offset + 8);
        return (bd.getFloat64(0, Endian.little), offset + 8);

      case TlvType.utf8String:
      case TlvType.utf8String | 0x01:
        final lenWidth = (type & 0x01) == 0 ? 1 : 2;
        final bd = ByteData.sublistView(data, offset, offset + lenWidth);
        final strLen = lenWidth == 1
            ? bd.getUint8(0)
            : bd.getUint16(0, Endian.little);
        offset += lenWidth;
        final str = String.fromCharCodes(data, offset, offset + strLen);
        return (str, offset + strLen);

      case TlvType.octetString:
      case TlvType.octetString | 0x01:
        final lenWidth = (type & 0x01) == 0 ? 1 : 2;
        final bd = ByteData.sublistView(data, offset, offset + lenWidth);
        final bytesLen = lenWidth == 1
            ? bd.getUint8(0)
            : bd.getUint16(0, Endian.little);
        offset += lenWidth;
        final bytes = Uint8List.fromList(
            data.sublist(offset, offset + bytesLen));
        return (bytes, offset + bytesLen);

      case TlvType.nullType:
        return (null, offset);

      case TlvType.structure:
        final map = <String, Object?>{};
        var fieldIndex = 0;
        while (offset < data.length &&
            data[offset] != TlvType.endOfContainer) {
          final (value, newOffset) = _decodeValue(data, offset);
          map['field_$fieldIndex'] = value;
          fieldIndex++;
          offset = newOffset;
        }
        if (offset < data.length) offset++; // skip end-of-container
        return (map, offset);

      case TlvType.array:
      case TlvType.list:
        final list = <Object?>[];
        while (offset < data.length &&
            data[offset] != TlvType.endOfContainer) {
          final (value, newOffset) = _decodeValue(data, offset);
          list.add(value);
          offset = newOffset;
        }
        if (offset < data.length) offset++;
        return (list, offset);

      default:
        return (null, offset);
    }
  }
}
