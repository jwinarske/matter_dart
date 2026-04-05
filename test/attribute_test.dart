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
library attribute_test;

import 'dart:typed_data';

import 'package:matter_dart/matter_dart.dart';
import 'package:test/test.dart';

import 'mock/mock_matter_bridge.dart';
import 'mock/mock_controller.dart';

void main() {
  late TestMatterBridge mock;
  late MatterClient client;

  setUp(() async {
    final result = await createTestClient();
    client = result.$1;
    mock = result.$2;
  });

  tearDown(() => client.close());

  group('AttributeReport', () {
    test('stores all fields correctly', () {
      const report = AttributeReport(
        nodeId: 0x1234,
        endpointId: 1,
        clusterId: 0x0006,
        attributeId: 0x0000,
        value: false,
        dataVersion: 42,
      );

      expect(report.nodeId, equals(0x1234));
      expect(report.endpointId, equals(1));
      expect(report.clusterId, equals(0x0006));
      expect(report.attributeId, equals(0x0000));
      expect(report.value, isFalse);
      expect(report.dataVersion, equals(42));
    });

    test('toString is descriptive', () {
      const report = AttributeReport(
        nodeId: 0x1234,
        endpointId: 1,
        clusterId: 0x0006,
        attributeId: 0x0000,
        value: true,
        dataVersion: 1,
      );
      final str = report.toString();
      expect(str, contains('1234'));
      expect(str, contains('0006'));
    });

    test('value can be null', () {
      const report = AttributeReport(
        nodeId: 0,
        endpointId: 0,
        clusterId: 0,
        attributeId: 0,
        value: null,
        dataVersion: 0,
      );
      expect(report.value, isNull);
    });
  });

  group('LevelControlCluster', () {
    test('moveToLevel rejects level > 254', () {
      final cluster = LevelControlCluster(Object() as dynamic, 0x1234, 1);
      expect(
        () => cluster.moveToLevel(level: 256),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('moveToLevel rejects negative level', () {
      final cluster = LevelControlCluster(Object() as dynamic, 0x1234, 1);
      expect(
        () => cluster.moveToLevel(level: -1),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
