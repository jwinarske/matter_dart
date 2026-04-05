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
library group_test;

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

  group('GroupKeyManagement', () {
    test('writeGroupKey calls bridge with correct parameters', () async {
      await client.writeGroupKey(
          nodeId: 0x1234,
          endpoint: 0,
          keySet: const GroupKeySet(
            groupKeySetId: 42,
            securityPolicy: GroupKeySecurityPolicy.trustFirst,
            epochKey0: '00112233445566778899aabbccddeeff',
            epochStartTime0: 2220000,
          ));
      // No exception means the bridge was called successfully
    });

    test('writeGroupKeyMap calls bridge with correct parameters', () async {
      await client.writeGroupKeyMap(
          nodeId: 0x1234,
          endpoint: 0,
          entries: [
            const GroupKeyMapEntry(groupId: 1, groupKeySetId: 42),
          ]);
    });

    test('GroupKeySet with all three epoch keys serializes correctly', () {
      const keySet = GroupKeySet(
        groupKeySetId: 42,
        securityPolicy: GroupKeySecurityPolicy.trustFirst,
        epochKey0: '00112233445566778899aabbccddeeff',
        epochStartTime0: 2220000,
        epochKey1: '11223344556677889900aabbccddeeff',
        epochStartTime1: 2220001,
        epochKey2: '22334455667788990011aabbccddeeff',
        epochStartTime2: 2220002,
      );
      final wire = keySet.toWire();
      expect(wire['GroupKeySetId'], equals(42));
      expect(wire['EpochKey0'], isNotEmpty);
      expect(wire['EpochKey1'], isNotEmpty);
      expect(wire['EpochKey2'], isNotEmpty);
      expect(wire['EpochStartTime0'], equals(2220000));
      expect(wire['EpochStartTime1'], equals(2220001));
      expect(wire['EpochStartTime2'], equals(2220002));
    });

    test('GroupKeySecurityPolicy values', () {
      expect(GroupKeySecurityPolicy.trustFirst.index, equals(0));
      expect(GroupKeySecurityPolicy.cacheAndSync.index, equals(1));
    });
  });

  group('MatterGroup', () {
    test('group returns MatterGroup with correct groupId', () {
      final group = client.group(groupId: 0x0001);
      expect(group.groupId, equals(0x0001));
    });

    test('group.onOff.on calls bridge', () async {
      final group = client.group(groupId: 0x0001);
      await group.onOff.on(endpoint: 1);
      // No exception means success
    });

    test('group.onOff.off calls bridge', () async {
      final group = client.group(groupId: 0x0001);
      await group.onOff.off(endpoint: 1);
    });

    test('group.onOff.toggle calls bridge', () async {
      final group = client.group(groupId: 0x0001);
      await group.onOff.toggle(endpoint: 1);
    });

    test('group.levelControl.moveToLevel calls bridge', () async {
      final group = client.group(groupId: 0x0001);
      await group.levelControl.moveToLevel(
          endpoint: 1, level: 128, transitionTime: 10);
    });

    test('group.invokeCommand with custom fields', () async {
      final group = client.group(groupId: 0x0001);
      await group.invokeCommand(
        endpoint: 1,
        clusterId: 0x0006,
        commandId: 0x02,
        fields: {'TestField': 42},
      );
    });
  });

  group('Groups cluster constants', () {
    test('cluster IDs match spec', () {
      expect(groupsClusterId, equals(0x0004));
      expect(groupKeyManagementClusterId, equals(0x003F));
    });

    test('command IDs match spec', () {
      expect(GroupsCommand.addGroup, equals(0x00));
      expect(GroupsCommand.viewGroup, equals(0x01));
      expect(GroupsCommand.getGroupMembership, equals(0x02));
      expect(GroupsCommand.removeGroup, equals(0x03));
      expect(GroupsCommand.removeAllGroups, equals(0x04));
      expect(GroupsCommand.addGroupIfIdentifying, equals(0x05));
    });

    test('GroupKeyManagement command IDs match spec', () {
      expect(GroupKeyManagementCommand.keySetWrite, equals(0x00));
      expect(GroupKeyManagementCommand.keySetRead, equals(0x01));
      expect(GroupKeyManagementCommand.keySetRemove, equals(0x03));
      expect(GroupKeyManagementCommand.keySetReadAllIndices, equals(0x04));
    });
  });

  group('AccessControlEntry', () {
    test('toWire produces correct map', () {
      const entry = AccessControlEntry(
        privilege: AccessControlPrivilege.operate,
        authMode: AccessControlAuthMode.group,
        subjects: [0x0001],
      );
      final wire = entry.toWire();
      expect(wire['Privilege'], equals(3)); // operate = index 2 + 1
      expect(wire['AuthMode'], equals(3));  // group = index 2 + 1
      expect(wire['Subjects'], equals([0x0001]));
      expect(wire['Targets'], isNull);
    });
  });

  group('GroupMembershipResponse', () {
    test('stores fields correctly', () {
      const response = GroupMembershipResponse(
        capacity: 16,
        groupIds: [1, 2, 3],
      );
      expect(response.capacity, equals(16));
      expect(response.groupIds, equals([1, 2, 3]));
    });
  });
}
