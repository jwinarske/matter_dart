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

@TestOn('vm')
library tlv_test;

import 'dart:typed_data';

import 'package:matter_dart/matter_dart.dart';
import 'package:test/test.dart';

void main() {
  group('TlvEncoder', () {
    test('encodes null', () {
      final bytes = TlvEncoder.encode(null);
      expect(bytes, isNotEmpty);
      expect(bytes[0], equals(TlvType.nullType));
    });

    test('encodes true', () {
      final bytes = TlvEncoder.encode(true);
      expect(bytes, isNotEmpty);
      // true = boolean base (0x08) | 1 = 0x09
      expect(bytes[0], equals(TlvType.boolean | 1));
    });

    test('encodes false', () {
      final bytes = TlvEncoder.encode(false);
      expect(bytes, isNotEmpty);
      // false = boolean base (0x08) | 0 = 0x08
      expect(bytes[0], equals(TlvType.boolean));
    });

    test('encodes small unsigned int', () {
      final bytes = TlvEncoder.encode(42);
      expect(bytes.length, equals(2)); // 1 type + 1 value
      expect(bytes[0] & 0x1F, equals(TlvType.unsignedInt));
      expect(bytes[1], equals(42));
    });

    test('encodes uint16', () {
      final bytes = TlvEncoder.encode(1024);
      expect(bytes.length, equals(3)); // 1 type + 2 value
    });

    test('encodes uint32', () {
      final bytes = TlvEncoder.encode(0xDEADBEEF);
      expect(bytes.length, equals(5)); // 1 type + 4 value
    });

    test('encodes negative int8', () {
      final bytes = TlvEncoder.encode(-5);
      expect(bytes.length, equals(2));
      expect(bytes[0] & 0x1F, equals(TlvType.signedInt));
    });

    test('encodes negative int16', () {
      final bytes = TlvEncoder.encode(-1000);
      expect(bytes.length, equals(3));
    });

    test('encodes float32', () {
      final bytes = TlvEncoder.encode(3.14);
      expect(bytes.isNotEmpty, isTrue);
      // Could be float32 or float64 depending on round-trip
    });

    test('encodes string', () {
      final bytes = TlvEncoder.encode('hello');
      expect(bytes.isNotEmpty, isTrue);
      expect(bytes[0] & 0x1F, equals(TlvType.utf8String));
    });

    test('encodes empty string', () {
      final bytes = TlvEncoder.encode('');
      expect(bytes.isNotEmpty, isTrue);
    });

    test('encodes octet string', () {
      final bytes = TlvEncoder.encode(Uint8List.fromList([1, 2, 3]));
      expect(bytes.isNotEmpty, isTrue);
      expect(bytes[0] & 0x1F, equals(TlvType.octetString));
    });

    test('encodes array', () {
      final bytes = TlvEncoder.encode(<Object?>[1, 2, 3]);
      expect(bytes.isNotEmpty, isTrue);
      expect(bytes[0], equals(TlvType.array));
      expect(bytes.last, equals(TlvType.endOfContainer));
    });

    test('encodes struct', () {
      final bytes = TlvEncoder.encode(<String, Object?>{
        'VendorId': 0xFFF1,
        'ProductId': 0x8000,
      });
      expect(bytes.isNotEmpty, isTrue);
      expect(bytes[0], equals(TlvType.structure));
      expect(bytes.last, equals(TlvType.endOfContainer));
    });

    test('rejects unsupported type', () {
      expect(
        () => TlvEncoder.encode(DateTime.now()),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('TlvDecoder', () {
    test('decodes null', () {
      final bytes = TlvEncoder.encode(null);
      final value = TlvDecoder.decode(bytes);
      expect(value, isNull);
    });

    test('decodes true', () {
      final bytes = TlvEncoder.encode(true);
      final value = TlvDecoder.decode(bytes);
      expect(value, isTrue);
    });

    test('decodes false', () {
      final bytes = TlvEncoder.encode(false);
      final value = TlvDecoder.decode(bytes);
      expect(value, isFalse);
    });

    test('round-trips uint8', () {
      final bytes = TlvEncoder.encode(42);
      final value = TlvDecoder.decode(bytes);
      expect(value, equals(42));
    });

    test('round-trips uint16', () {
      final bytes = TlvEncoder.encode(1024);
      final value = TlvDecoder.decode(bytes);
      expect(value, equals(1024));
    });

    test('round-trips uint32', () {
      final bytes = TlvEncoder.encode(0xDEADBEEF);
      final value = TlvDecoder.decode(bytes);
      expect(value, equals(0xDEADBEEF));
    });

    test('round-trips negative int8', () {
      final bytes = TlvEncoder.encode(-5);
      final value = TlvDecoder.decode(bytes);
      expect(value, equals(-5));
    });

    test('round-trips negative int16', () {
      final bytes = TlvEncoder.encode(-1000);
      final value = TlvDecoder.decode(bytes);
      expect(value, equals(-1000));
    });

    test('round-trips string', () {
      final bytes = TlvEncoder.encode('hello Matter');
      final value = TlvDecoder.decode(bytes);
      expect(value, equals('hello Matter'));
    });

    test('round-trips octet string', () {
      final original = Uint8List.fromList([1, 2, 3, 4]);
      final bytes = TlvEncoder.encode(original);
      final value = TlvDecoder.decode(bytes) as Uint8List;
      expect(value, equals(original));
    });

    test('round-trips empty array', () {
      final bytes = TlvEncoder.encode(<Object?>[]);
      final value = TlvDecoder.decode(bytes) as List;
      expect(value, isEmpty);
    });

    test('round-trips array of ints', () {
      final bytes = TlvEncoder.encode(<Object?>[1, 2, 3]);
      final value = TlvDecoder.decode(bytes) as List;
      expect(value, equals([1, 2, 3]));
    });

    test('decodes empty bytes as null', () {
      final value = TlvDecoder.decode(Uint8List(0));
      expect(value, isNull);
    });
  });

  group('TlvType constants', () {
    test('match Matter specification values', () {
      expect(TlvType.signedInt, equals(0x00));
      expect(TlvType.unsignedInt, equals(0x04));
      expect(TlvType.boolean, equals(0x08));
      expect(TlvType.floatingPoint, equals(0x0A));
      expect(TlvType.utf8String, equals(0x0C));
      expect(TlvType.octetString, equals(0x10));
      expect(TlvType.nullType, equals(0x14));
      expect(TlvType.structure, equals(0x15));
      expect(TlvType.array, equals(0x16));
      expect(TlvType.list, equals(0x17));
      expect(TlvType.endOfContainer, equals(0x18));
    });
  });
}
