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

// Subscribe to OnOff attribute changes on a commissioned light.
// Requires: a previously commissioned node 0x1234.

// ignore_for_file: avoid_print

import 'dart:async';
import 'package:matter_dart/matter_dart.dart';

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  try {
    if (client.nodes.isEmpty) {
      print('No commissioned nodes. Run commission_device.dart first.');
      return;
    }
    final node = client.node(0x1234);

    print('Subscribing to OnOff on endpoint 1...');
    final sub = await node.subscribeAttribute(
      endpointId: 1,
      clusterId: 0x0006,
      attributeId: 0x0000,
      minIntervalSeconds: 0,
      maxIntervalSeconds: 5,
    );

    final subscription = sub.reports.listen((report) {
      final on = report.value as bool;
      print(
        'OnOff: ${on ? "ON" : "OFF"}  '
        '(node 0x${report.nodeId.toRadixString(16)})',
      );
    });

    await Future<void>.delayed(const Duration(seconds: 30));

    await subscription.cancel();
    await sub.shutdown();
  } on MatterNodeNotFoundException {
    print('Node 0x1234 not found. Commission a device first.');
  } finally {
    await client.close();
  }
}
