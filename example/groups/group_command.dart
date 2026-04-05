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

// Send multicast OnOff commands to an entire group.
// Requires example/groups/setup_group.dart to have been run first.

// ignore_for_file: avoid_print

import 'package:matter_dart/matter_dart.dart';

const _groupId = 0x0001;
const _endpoint = 1;

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  final group = client.group(groupId: _groupId);

  print('Sending ON to group 0x${_groupId.toRadixString(16)}...');
  await group.onOff.on(endpoint: _endpoint);
  // Multicast — fire and forget. All devices in the group turn on.

  await Future<void>.delayed(const Duration(seconds: 2));

  print('Sending MoveToLevel(128) to group...');
  await group.levelControl.moveToLevel(
    endpoint: _endpoint,
    level: 128,
    transitionTime: 10,
  );

  await Future<void>.delayed(const Duration(seconds: 2));

  print('Sending OFF to group...');
  await group.onOff.off(endpoint: _endpoint);

  await client.close();
}
