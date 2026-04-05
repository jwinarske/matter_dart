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

// matter_client.dart — top-level Matter controller.

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'commissioning.dart';
import 'exceptions.dart';
import 'ffi/codec.dart';
import 'ffi/native_bridge.dart';
import 'ffi/types.dart';
import 'matter_group.dart';
import 'matter_node.dart';

/// Abstract interface for the bridge ABI, enabling mock injection.
abstract class MatterBridgeAbi {
  Object? controllerCreate(int eventsPort, String storagePath);
  void controllerDestroy(Object handle);
  void commission(Object handle, int nodeId, String payload, int resultPort);
  void unpair(Object handle, int nodeId, int resultPort);
  void readAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int resultPort,
  );
  void writeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    Uint8List tlvBuf,
    int resultPort,
  );
  void invokeCommand(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  );
  Object? subscribeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int minInterval,
    int maxInterval,
    int reportsPort,
  );
  void subscriptionShutdown(Object subHandle);
  Object? subscribeEvent(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int eventId,
    int minInterval,
    int maxInterval,
    int eventsPort,
  );
  void groupsAddGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    String groupName,
    int resultPort,
  );
  void groupsRemoveGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  );
  void groupsViewGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  );
  void groupsGetMembership(
    Object handle,
    int nodeId,
    int endpointId,
    int resultPort,
  );
  void groupKeySetWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List keySetJson,
    int resultPort,
  );
  void groupKeyMapWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List mapJson,
    int resultPort,
  );
  void groupInvokeCommand(
    Object handle,
    int groupId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  );
}

/// Matter controller. Manages fabric state, commissioned nodes, and groups.
///
/// ```dart
/// final client = await MatterClient.create(
///     storagePath: '/tmp/matter_dart');
///
/// // Commission a device
/// final node = await client.commission(
///     nodeId: 0x1234, setupPayload: 'MT:-24J0AFN00KA0648G00');
/// ```
class MatterClient {
  final Object _handle;
  final MatterBridgeAbi _bridge;
  final StreamController<dynamic> _eventsController;
  final ReceivePort? _eventsPort;

  final _nodes = <int, MatterNode>{};
  final _nodeAddedCtrl = StreamController<MatterNode>.broadcast();
  final _nodeRemovedCtrl = StreamController<MatterNode>.broadcast();

  Stream<MatterNode> get nodeAdded => _nodeAddedCtrl.stream;
  Stream<MatterNode> get nodeRemoved => _nodeRemovedCtrl.stream;

  MatterClient._(
    this._handle,
    this._bridge,
    this._eventsController, [
    this._eventsPort,
  ]) {
    _eventsController.stream.listen(_onEvent);
  }

  /// Create a controller. [storagePath] persists fabric state and
  /// operational credentials between sessions.
  ///
  /// The native bridge library (libmatter_bridge.so/.dylib) must be
  /// available — it is built automatically by the Dart build hook
  /// (hooks/build.dart) when you run `dart run` or `flutter build`.
  ///
  /// For testing without the native library, use [createWithMock].
  static Future<MatterClient> create({required String storagePath}) async {
    final NativeMatterBridge bridge;
    try {
      bridge = NativeMatterBridge.load();
    } on ArgumentError catch (e) {
      throw MatterInitException(
        'Failed to load native bridge: $e. '
        'Ensure the Matter SDK is built (see README).',
      );
    }

    final eventsPort = ReceivePort('matter.events');
    final eventsCtrl = StreamController<dynamic>.broadcast();
    eventsPort.listen(eventsCtrl.add);
    final handle = bridge.controllerCreate(
      eventsPort.sendPort.nativePort,
      storagePath,
    );
    if (handle == null) {
      eventsPort.close();
      throw const MatterInitException('Failed to initialise Matter controller');
    }
    return MatterClient._(handle, bridge, eventsCtrl, eventsPort);
  }

  /// Create a controller backed by a mock bridge (for testing).
  static Future<MatterClient> createWithMock(
    MatterBridgeAbi mock, {
    required String storagePath,
  }) async {
    final eventsCtrl = StreamController<dynamic>.broadcast();
    final handle = mock.controllerCreate(0, storagePath);
    if (handle == null) {
      throw const MatterInitException('Failed to initialise Matter controller');
    }
    return MatterClient._(handle, mock, eventsCtrl);
  }

  // ── Commissioning ──────────────────────────────────────────────────────────

  /// Commission a device into this fabric.
  /// [setupPayload] is a QR code (MT:...) or 11-digit manual code.
  ///
  /// Yields [CommissioningStageEvent]s during the process.
  /// Completes with the commissioned [MatterNode].
  Future<MatterNode> commission({
    required int nodeId,
    required String setupPayload,
    void Function(CommissioningStageEvent)? onStage,
  }) async {
    final port = ReceivePort('matter.commission');
    final done = Completer<MatterNode>();

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      switch (msg[0]) {
        case WireDiscriminator.commissionStage:
          final stage = GlazeCodec.decode<CommissioningStageEvent>(msg, 1);
          onStage?.call(stage);
        case WireDiscriminator.nodeAdded:
          final info = GlazeCodec.decode<MatterNodeInfo>(msg, 1);
          final node = _upsertNode(info);
          if (!done.isCompleted) done.complete(node);
          port.close();
        case WireDiscriminator.error:
          final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
          if (!done.isCompleted) {
            done.completeError(MatterCommissionException(err.message));
          }
          port.close();
      }
    });

    _bridge.commission(_handle, nodeId, setupPayload, port.sendPort.nativePort);

    return done.future;
  }

  /// Remove a node from the fabric.
  Future<void> unpair(int nodeId) async {
    final port = ReceivePort('matter.unpair');
    final done = Completer<void>();

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      switch (msg[0]) {
        case WireDiscriminator.nodeRemoved:
          _nodes.remove(nodeId);
          if (!done.isCompleted) done.complete();
          port.close();
        case WireDiscriminator.error:
          final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
          if (!done.isCompleted) {
            done.completeError(MatterOperationException(err.message));
          }
          port.close();
      }
    });

    _bridge.unpair(_handle, nodeId, port.sendPort.nativePort);
    return done.future;
  }

  // ── Node access ────────────────────────────────────────────────────────────

  /// All nodes currently in the fabric.
  List<MatterNode> get nodes => List.unmodifiable(_nodes.values);

  /// Access a specific commissioned node.
  MatterNode node(int nodeId) =>
      _nodes[nodeId] ?? (throw MatterNodeNotFoundException(nodeId));

  // ── Group access ────────────────────────────────────────────────────────

  /// Access a group for multicast operations.
  /// The group must be configured on all target devices before commands
  /// will be accepted — use [MatterNode.groups] to add devices to the group,
  /// and [writeGroupKey] to install shared keys.
  MatterGroup group({required int groupId}) =>
      MatterGroup(_handle, _bridge, groupId);

  /// Install a group key set on a node (GroupKeyManagement cluster).
  Future<void> writeGroupKey({
    required int nodeId,
    required int endpoint,
    required GroupKeySet keySet,
  }) async {
    final json = GlazeCodec.encode(keySet.toWire());
    _bridge.groupKeySetWrite(_handle, nodeId, endpoint, json, 0);
  }

  /// Write the group key map (group_id → key_set_id) on a node.
  Future<void> writeGroupKeyMap({
    required int nodeId,
    required int endpoint,
    required List<GroupKeyMapEntry> entries,
  }) async {
    final json = GlazeCodec.encode({
      'entries': entries.map((e) => e.toWire()).toList(),
    });
    _bridge.groupKeyMapWrite(_handle, nodeId, endpoint, json, 0);
  }

  Future<void> close() async {
    _bridge.controllerDestroy(_handle);
    _eventsPort?.close();
    await _nodeAddedCtrl.close();
    await _nodeRemovedCtrl.close();
    await _eventsController.close();
  }

  // ── Internal ──────────────────────────────────────────────────────────────

  MatterNode _upsertNode(MatterNodeInfo info) {
    // For mock testing, _clientHandle is the mock's handle object.
    // In production, this will be a Pointer<Void>.
    final node = MatterNode(_handle, info, _bridge);
    _nodes[info.nodeId] = node;
    _nodeAddedCtrl.add(node);
    return node;
  }

  void _onEvent(dynamic msg) {
    if (msg is! Uint8List) return;
    switch (msg[0]) {
      case WireDiscriminator.nodeAdded:
        final info = GlazeCodec.decode<MatterNodeInfo>(msg, 1);
        _upsertNode(info);
      case WireDiscriminator.nodeRemoved:
        final info = GlazeCodec.decode<MatterNodeInfo>(msg, 1);
        final removed = _nodes.remove(info.nodeId);
        if (removed != null) _nodeRemovedCtrl.add(removed);
    }
  }
}
