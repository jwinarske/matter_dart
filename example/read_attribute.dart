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
