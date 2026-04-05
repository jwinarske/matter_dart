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

// Read attributes from a commissioned Matter device.
// Requires a pre-commissioned node 0x1234.

import 'package:matter_dart/matter_dart.dart';

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  final node = client.node(0x1234);

  // Read OnOff state from endpoint 1
  final onOff = await node.readAttribute(
      endpointId: 1, clusterId: 0x0006, attributeId: 0x0000);
  print('OnOff: ${onOff.value}');

  // Read current level from endpoint 1
  final level = await node.readAttribute(
      endpointId: 1, clusterId: 0x0008, attributeId: 0x0000);
  print('Level: ${level.value}');

  await client.close();
}
