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
// Requires: a previously commissioned node 0x1234.

// ignore_for_file: avoid_print

import 'package:matter_dart/matter_dart.dart';

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  try {
    final node = client.node(0x1234);

    final onOff = await node.readAttribute(
      endpointId: 1,
      clusterId: 0x0006,
      attributeId: 0x0000,
    );
    print('OnOff: ${onOff.value}');

    final level = await node.readAttribute(
      endpointId: 1,
      clusterId: 0x0008,
      attributeId: 0x0000,
    );
    print('Level: ${level.value}');
  } on MatterNodeNotFoundException {
    print('Node 0x1234 not found. Commission a device first.');
  } finally {
    await client.close();
  }
}
