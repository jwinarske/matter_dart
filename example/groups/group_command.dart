// Send multicast OnOff commands to an entire group.
// Requires example/groups/setup_group.dart to have been run first.

import 'package:matter_dart/matter_dart.dart';

const _groupId  = 0x0001;
const _endpoint = 1;

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  final group  = client.group(groupId: _groupId);

  print('Sending ON to group 0x${_groupId.toRadixString(16)}...');
  await group.onOff.on(endpoint: _endpoint);
  // Multicast — fire and forget. All devices in the group turn on.

  await Future<void>.delayed(const Duration(seconds: 2));

  print('Sending MoveToLevel(128) to group...');
  await group.levelControl.moveToLevel(
      endpoint: _endpoint, level: 128, transitionTime: 10);

  await Future<void>.delayed(const Duration(seconds: 2));

  print('Sending OFF to group...');
  await group.onOff.off(endpoint: _endpoint);

  await client.close();
}
