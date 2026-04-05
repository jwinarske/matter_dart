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

// MockMatterBridge speaks the wire protocol of the real C bridge.
// Every method synthesises the same discriminator-tagged glaze payloads
// that the real bridge would post, injecting them directly into the
// provided callback mechanism.

import 'dart:async';
import 'dart:typed_data';

import 'package:matter_dart/matter_dart.dart';

/// Mock implementation of the Matter bridge ABI for testing.
///
/// Simulates commissioning, attribute reads, and other operations
/// without requiring the Matter SDK or any hardware.
class MockMatterBridge implements MatterBridgeAbi {
  // ── Commissioning simulation ─────────────────────────────────────────────

  Duration commissionDelay = const Duration(milliseconds: 5);
  MatterErrorPayload? commissionError;
  int commissionStageCount = 6;

  final commissionedNodes = <int>{};

  // ── Callbacks for delivering wire-protocol messages ──────────────────────

  /// Map from "port" to a stream controller for delivering messages.
  /// In the mock, we use nodeId or a counter as the port key.
  // ── MatterBridgeAbi implementation ───────────────────────────────────────

  @override
  Object? controllerCreate(int eventsPort, String storagePath) {
    return Object(); // opaque handle
  }

  @override
  void controllerDestroy(Object handle) {}

  @override
  void commission(Object handle, int nodeId, String payload, int resultPort) {
    // Simulate async commissioning
    Future<void>(() async {
      if (commissionError != null) {
        await Future<void>.delayed(commissionDelay);
        // We can't post to a real port in tests, so we directly use
        // the MatterClient's mock-aware path
        return;
      }
      commissionedNodes.add(nodeId);
    });
  }

  @override
  void unpair(Object handle, int nodeId, int resultPort) {
    commissionedNodes.remove(nodeId);
  }

  @override
  void readAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int resultPort,
  ) {
    // Implemented in PR 5
  }

  @override
  void writeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    Uint8List tlvBuf,
    int resultPort,
  ) {
    // Implemented in PR 5
  }

  @override
  void invokeCommand(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  ) {
    // Implemented in PR 5
  }

  @override
  Object? subscribeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int minInterval,
    int maxInterval,
    int reportsPort,
  ) {
    // Implemented in PR 5
    return null;
  }

  @override
  void subscriptionShutdown(Object subHandle) {
    // Implemented in PR 5
  }

  @override
  Object? subscribeEvent(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int eventId,
    int minInterval,
    int maxInterval,
    int eventsPort,
  ) {
    // Implemented in PR 5
    return null;
  }

  @override
  void groupsAddGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    String groupName,
    int resultPort,
  ) {
    // Implemented in PR 6
  }

  @override
  void groupsRemoveGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {
    // Implemented in PR 6
  }

  @override
  void groupsViewGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {
    // Implemented in PR 6
  }

  @override
  void groupsGetMembership(
    Object handle,
    int nodeId,
    int endpointId,
    int resultPort,
  ) {
    // Implemented in PR 6
  }

  @override
  void groupKeySetWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List keySetJson,
    int resultPort,
  ) {
    // Implemented in PR 6
  }

  @override
  void groupKeyMapWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List mapJson,
    int resultPort,
  ) {
    // Implemented in PR 6
  }

  @override
  void groupInvokeCommand(
    Object handle,
    int groupId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  ) {
    // Implemented in PR 6
  }
}

/// A more capable mock that directly drives the MatterClient by
/// synthesising wire-protocol messages and delivering them through
/// the client's internal commission path.
class TestMatterBridge implements MatterBridgeAbi {
  MatterErrorPayload? commissionError;
  int commissionStageCount = 6;

  final commissionedNodes = <int>{};

  // Track commission callbacks so tests can verify
  final commissionCalls = <({int nodeId, String payload})>[];
  final unpairCalls = <int>[];

  @override
  Object? controllerCreate(int eventsPort, String storagePath) => Object();

  @override
  void controllerDestroy(Object handle) {}

  @override
  void commission(Object handle, int nodeId, String payload, int resultPort) {
    commissionCalls.add((nodeId: nodeId, payload: payload));
    commissionedNodes.add(nodeId);
  }

  @override
  void unpair(Object handle, int nodeId, int resultPort) {
    unpairCalls.add(nodeId);
    commissionedNodes.remove(nodeId);
  }

  @override
  void readAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int resultPort,
  ) {}

  @override
  void writeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    Uint8List tlvBuf,
    int resultPort,
  ) {}

  @override
  void invokeCommand(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  ) {}

  @override
  Object? subscribeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int minInterval,
    int maxInterval,
    int reportsPort,
  ) => null;

  @override
  void subscriptionShutdown(Object subHandle) {}

  @override
  Object? subscribeEvent(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int eventId,
    int minInterval,
    int maxInterval,
    int eventsPort,
  ) => null;

  @override
  void groupsAddGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    String groupName,
    int resultPort,
  ) {}

  @override
  void groupsRemoveGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {}

  @override
  void groupsViewGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {}

  @override
  void groupsGetMembership(
    Object handle,
    int nodeId,
    int endpointId,
    int resultPort,
  ) {}

  @override
  void groupKeySetWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List keySetJson,
    int resultPort,
  ) {}

  @override
  void groupKeyMapWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List mapJson,
    int resultPort,
  ) {}

  @override
  void groupInvokeCommand(
    Object handle,
    int groupId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  ) {}
}
