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

// Commission a Matter device and print its basic information.
// Usage: dart run example/commission_device.dart <setup_payload> [<node_id>]

// ignore_for_file: avoid_print

import 'package:matter_dart/matter_dart.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    print('Usage: dart run example/commission_device.dart <qr_or_manual_code>');
    print('  QR code example:  MT:-24J0AFN00KA0648G00');
    print('  Manual code:      34970112332');
    return;
  }

  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  try {
    print('Commissioning...');
    final node = await client.commission(
      nodeId: 0x1234,
      setupPayload: args[0],
      onStage: (s) => print('  Stage: ${s.stageName}'),
    );

    print('\nCommissioned node 0x${node.nodeId.toRadixString(16)}');

    // Read basic information
    final vendorName = await node
        .endpoint(0)
        .readAttribute(clusterId: 0x0028, attributeId: 0x0001);
    final productName = await node
        .endpoint(0)
        .readAttribute(clusterId: 0x0028, attributeId: 0x0003);

    print('Vendor:  ${vendorName.value}');
    print('Product: ${productName.value}');
  } on MatterCommissionException catch (e) {
    print('Commissioning failed: ${e.message}');
  } finally {
    await client.close();
  }
}
