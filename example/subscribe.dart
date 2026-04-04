// Subscribe to OnOff attribute changes on a commissioned light.

import 'dart:async';
import 'package:matter_dart/matter_dart.dart';

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  final node   = client.node(0x1234);

  print('Subscribing to OnOff on endpoint 1...');
  final sub = await node.subscribeAttribute(
      endpointId: 1, clusterId: 0x0006, attributeId: 0x0000,
      minIntervalSeconds: 0, maxIntervalSeconds: 5);

  // Listen for state changes — zero-copy AttributeReport delivered via
  // Dart_PostCObject_DL from the Matter SDK event loop thread
  final subscription = sub.reports.listen((report) {
    final on = report.value as bool;
    print('OnOff: ${on ? "ON" : "OFF"}  '
          '(node 0x${report.nodeId.toRadixString(16)})');
  });

  // Keep listening for 30 seconds
  await Future<void>.delayed(const Duration(seconds: 30));

  await subscription.cancel();
  await sub.shutdown();
  await client.close();
}
