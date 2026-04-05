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

// Full group setup: create group, install key, add two light nodes.
// After this runs, example/groups/group_command.dart sends multicast commands.

import 'package:matter_dart/matter_dart.dart';

const _groupId     = 0x0001;
const _keySetId    = 42;
const _node1       = 0x1234;
const _node2       = 0x5678;
const _endpoint    = 1;

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');

  // ── Step 1: write the group key set to both nodes ─────────────────────────
  // The key set defines the shared symmetric key used to encrypt multicast.
  // All nodes in a group must have the same key set before they will accept
  // multicast commands from the controller.
  const keySet = GroupKeySet(
    groupKeySetId:     _keySetId,
    securityPolicy:    GroupKeySecurityPolicy.trustFirst,
    epochKey0:         '00112233445566778899aabbccddeeff',
    epochStartTime0:   2220000,
    epochKey1:         '11223344556677889900aabbccddeeff',
    epochStartTime1:   2220001,
    epochKey2:         '22334455667788990011aabbccddeeff',
    epochStartTime2:   2220002,
  );

  print('Writing group key set to node 0x${_node1.toRadixString(16)}...');
  await client.writeGroupKey(
      nodeId: _node1, endpoint: 0, keySet: keySet);

  print('Writing group key set to node 0x${_node2.toRadixString(16)}...');
  await client.writeGroupKey(
      nodeId: _node2, endpoint: 0, keySet: keySet);

  // ── Step 2: write the group key map (group → key binding) ─────────────────
  const keyMap = [GroupKeyMapEntry(groupId: _groupId, groupKeySetId: _keySetId)];

  await client.writeGroupKeyMap(
      nodeId: _node1, endpoint: 0, entries: keyMap);
  await client.writeGroupKeyMap(
      nodeId: _node2, endpoint: 0, entries: keyMap);

  // ── Step 3: add both nodes to the group via unicast AddGroup ──────────────
  // This is a unicast command to each device, telling it to join the group.
  print('Adding nodes to group $_groupId...');
  await client.node(_node1).groups(_endpoint).addGroup(
      groupId: _groupId, name: 'Living Room Lights');
  await client.node(_node2).groups(_endpoint).addGroup(
      groupId: _groupId, name: 'Living Room Lights');

  print('\nGroup setup complete.');
  print('Run example/groups/group_command.dart to send multicast commands.');

  await client.close();
}
