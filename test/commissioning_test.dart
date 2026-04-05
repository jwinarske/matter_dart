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
library commissioning_test;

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

  group('MatterClient creation', () {
    test('creates successfully with mock bridge', () {
      expect(client, isNotNull);
      expect(client.nodes, isEmpty);
    });

    test('throws MatterInitException when controller creation fails', () async {
      final failMock = _FailingBridge();
      expect(
        () => MatterClient.createWithMock(failMock, storagePath: ':memory:'),
        throwsA(isA<MatterInitException>()),
      );
    });
  });

  group('commission', () {
    test('records commission call with correct parameters', () async {
      // Since commission is async and the mock doesn't post back wire
      // messages through a real ReceivePort, we verify the bridge was called.
      mock.commissionCalls.clear();

      // Start commission — it won't complete because the mock doesn't
      // post back a NodeAdded message. That's okay for this test.
      // We just verify the bridge method was invoked correctly.
      client
          .commission(nodeId: 0x1234, setupPayload: 'MT:-24J0AFN00KA0648G00')
          .ignore();

      // Allow microtasks to run
      await Future<void>.delayed(Duration.zero);

      expect(mock.commissionCalls, hasLength(1));
      expect(mock.commissionCalls.first.nodeId, equals(0x1234));
      expect(
        mock.commissionCalls.first.payload,
        equals('MT:-24J0AFN00KA0648G00'),
      );
    });

    test('mock tracks commissioned nodes', () async {
      client
          .commission(nodeId: 0x1234, setupPayload: 'MT:-24J0AFN00KA0648G00')
          .ignore();
      await Future<void>.delayed(Duration.zero);

      expect(mock.commissionedNodes, contains(0x1234));
    });
  });

  group('unpair', () {
    test('calls bridge unpair with correct node ID', () async {
      // First commission a node (in mock, this just tracks it)
      client.commission(nodeId: 0x1234, setupPayload: 'MT:test').ignore();
      await Future<void>.delayed(Duration.zero);

      // unpair() now awaits a ReceivePort response, but mock doesn't
      // post back. Start it and verify the bridge was called.
      client.unpair(0x1234).ignore();
      await Future<void>.delayed(Duration.zero);

      expect(mock.unpairCalls, contains(0x1234));
      expect(mock.commissionedNodes, isNot(contains(0x1234)));
    });
  });

  group('node access', () {
    test('nodes list is initially empty', () {
      expect(client.nodes, isEmpty);
    });

    test('throws MatterNodeNotFoundException for unknown node', () {
      expect(
        () => client.node(0x9999),
        throwsA(isA<MatterNodeNotFoundException>()),
      );
    });
  });

  group('exceptions', () {
    test('MatterInitException has descriptive message', () {
      const e = MatterInitException('test failure');
      expect(e.toString(), contains('test failure'));
    });

    test('MatterCommissionException has descriptive message', () {
      const e = MatterCommissionException('PASE timeout');
      expect(e.toString(), contains('PASE timeout'));
    });

    test('MatterOperationException has descriptive message', () {
      const e = MatterOperationException('Unsupported attribute');
      expect(e.toString(), contains('Unsupported attribute'));
    });

    test('MatterNodeNotFoundException includes node ID', () {
      const e = MatterNodeNotFoundException(0x1234);
      expect(e.toString(), contains('1234'));
    });

    test('MatterGroupCommandException has descriptive message', () {
      const e = MatterGroupCommandException('No key');
      expect(e.toString(), contains('No key'));
    });
  });

  group('MatterErrorPayload', () {
    test('toString includes code and message', () {
      const p = MatterErrorPayload(code: 0x0A, message: 'test error');
      expect(p.toString(), contains('0xa'));
      expect(p.toString(), contains('test error'));
    });
  });

  group('wire types', () {
    test('WireDiscriminator constants match protocol spec', () {
      expect(WireDiscriminator.attributeReport, equals(0x01));
      expect(WireDiscriminator.eventReport, equals(0x02));
      expect(WireDiscriminator.commandResponse, equals(0x03));
      expect(WireDiscriminator.writeResponse, equals(0x04));
      expect(WireDiscriminator.commissionStage, equals(0x05));
      expect(WireDiscriminator.nodeAdded, equals(0x06));
      expect(WireDiscriminator.nodeRemoved, equals(0x07));
      expect(WireDiscriminator.subscriptionEstablished, equals(0x08));
      expect(WireDiscriminator.subscriptionTerminated, equals(0x09));
      expect(WireDiscriminator.groupCommandResult, equals(0x20));
      expect(WireDiscriminator.error, equals(0x30));
      expect(WireDiscriminator.sentinel, equals(0xFF));
    });
  });

  group('GroupKeySet', () {
    test('toWire produces correct map', () {
      const keySet = GroupKeySet(
        groupKeySetId: 42,
        securityPolicy: GroupKeySecurityPolicy.trustFirst,
        epochKey0: '00112233445566778899aabbccddeeff',
        epochStartTime0: 2220000,
      );
      final wire = keySet.toWire();
      expect(wire['GroupKeySetId'], equals(42));
      expect(wire['SecurityPolicy'], equals(0));
      expect(wire['EpochKey0'], equals('00112233445566778899aabbccddeeff'));
      expect(wire.containsKey('EpochKey1'), isFalse);
    });
  });

  group('GroupKeyMapEntry', () {
    test('toWire produces correct map', () {
      const entry = GroupKeyMapEntry(groupId: 1, groupKeySetId: 42);
      final wire = entry.toWire();
      expect(wire['GroupId'], equals(1));
      expect(wire['GroupKeySetId'], equals(42));
    });
  });

  group('CommissioningStageEvent', () {
    test('toString is descriptive', () {
      const e = CommissioningStageEvent(
        stageIndex: 2,
        stageCount: 6,
        stageName: 'CASESession',
      );
      expect(e.toString(), contains('2/6'));
      expect(e.toString(), contains('CASESession'));
    });
  });
}

/// A mock bridge that fails controller creation.
class _FailingBridge extends TestMatterBridge {
  @override
  Object? controllerCreate(int eventsPort, String storagePath) => null;
}
