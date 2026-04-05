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

// matter_node.dart — A commissioned Matter device in the fabric.

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'commissioning.dart';
import 'exceptions.dart';
import 'ffi/codec.dart';
import 'ffi/types.dart';
import 'matter_attribute.dart';
import 'matter_client.dart';
import 'matter_endpoint.dart';
import 'matter_group.dart';
import 'subscription.dart';
import 'tlv.dart';

/// A commissioned Matter device.
class MatterNode {
  final Object _clientHandle;
  final MatterBridgeAbi? _bridge;
  final MatterNodeInfo info;

  MatterNode(this._clientHandle, this.info, [this._bridge]);

  int get nodeId => info.nodeId;

  /// Access a specific endpoint on this node.
  MatterEndpoint endpoint(int endpointId) =>
      MatterEndpoint(_clientHandle, nodeId, endpointId, _bridge);

  // ── Attribute reads ──────────────────────────────────────────────────────

  /// Read a single attribute. Completes with the first [AttributeReport]
  /// received, or throws [MatterOperationException] on error.
  Future<AttributeReport> readAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
  }) async {
    final bridge = _requireBridge();
    final port = ReceivePort('matter.read_attr');
    final done = Completer<AttributeReport>();

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      switch (msg[0]) {
        case WireDiscriminator.attributeReport:
          final report = GlazeCodec.decode<AttributeReport>(msg, 1);
          if (!done.isCompleted) done.complete(report);
          port.close();
        case WireDiscriminator.sentinel:
          if (!done.isCompleted) {
            done.completeError(
              const MatterOperationException('Attribute not found'),
            );
          }
          port.close();
        case WireDiscriminator.error:
          final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
          if (!done.isCompleted) {
            done.completeError(MatterOperationException(err.message));
          }
          port.close();
      }
    });

    bridge.readAttribute(
      _clientHandle,
      nodeId,
      endpointId,
      clusterId,
      attributeId,
      port.sendPort.nativePort,
    );
    return done.future;
  }

  /// Read all attributes on an endpoint/cluster (wildcard read).
  /// Collects all [AttributeReport]s until the sentinel (0xFF) arrives.
  Future<List<AttributeReport>> readAttributeAll({
    required int endpointId,
    required int clusterId,
  }) async {
    final bridge = _requireBridge();
    final port = ReceivePort('matter.read_attr_all');
    final done = Completer<List<AttributeReport>>();
    final reports = <AttributeReport>[];

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      switch (msg[0]) {
        case WireDiscriminator.attributeReport:
          reports.add(GlazeCodec.decode<AttributeReport>(msg, 1));
        case WireDiscriminator.sentinel:
          if (!done.isCompleted) done.complete(List.unmodifiable(reports));
          port.close();
        case WireDiscriminator.error:
          final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
          if (!done.isCompleted) {
            done.completeError(MatterOperationException(err.message));
          }
          port.close();
      }
    });

    // 0xFFFF = wildcard endpoint, 0xFFFFFFFF = wildcard attribute
    bridge.readAttribute(
      _clientHandle,
      nodeId,
      endpointId,
      clusterId,
      0xFFFFFFFF,
      port.sendPort.nativePort,
    );
    return done.future;
  }

  // ── Attribute writes ─────────────────────────────────────────────────────

  /// Write an attribute value. [value] is TLV-encoded by [TlvEncoder].
  /// Completes when the write response is received.
  Future<void> writeAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
    required Object? value,
  }) async {
    final bridge = _requireBridge();
    final tlv = TlvEncoder.encode(value);
    final port = ReceivePort('matter.write_attr');
    final done = Completer<void>();

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      switch (msg[0]) {
        case WireDiscriminator.writeResponse:
          // 4-byte little-endian status code
          final code = msg.length >= 5
              ? ByteData.sublistView(msg, 1, 5).getUint32(0, Endian.little)
              : 0;
          if (code == 0) {
            if (!done.isCompleted) done.complete();
          } else {
            if (!done.isCompleted) {
              done.completeError(
                MatterOperationException('Write failed (status 0x${code.toRadixString(16)})'),
              );
            }
          }
          port.close();
        case WireDiscriminator.error:
          final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
          if (!done.isCompleted) {
            done.completeError(MatterOperationException(err.message));
          }
          port.close();
      }
    });

    bridge.writeAttribute(
      _clientHandle,
      nodeId,
      endpointId,
      clusterId,
      attributeId,
      tlv,
      port.sendPort.nativePort,
    );
    return done.future;
  }

  // ── Command invocation ───────────────────────────────────────────────────

  /// Invoke a cluster command. [fields] are TLV-encoded by [TlvEncoder].
  /// Completes when the command response is received.
  Future<void> invokeCommand({
    required int endpointId,
    required int clusterId,
    required int commandId,
    Map<String, Object?> fields = const {},
  }) async {
    final bridge = _requireBridge();
    final tlv = TlvEncoder.encode(fields);
    final port = ReceivePort('matter.invoke_cmd');
    final done = Completer<void>();

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      switch (msg[0]) {
        case WireDiscriminator.commandResponse:
          final code = msg.length >= 5
              ? ByteData.sublistView(msg, 1, 5).getUint32(0, Endian.little)
              : 0;
          if (code == 0) {
            if (!done.isCompleted) done.complete();
          } else {
            if (!done.isCompleted) {
              done.completeError(
                MatterOperationException(
                    'Command failed (status 0x${code.toRadixString(16)})'),
              );
            }
          }
          port.close();
        case WireDiscriminator.error:
          final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
          if (!done.isCompleted) {
            done.completeError(MatterOperationException(err.message));
          }
          port.close();
      }
    });

    bridge.invokeCommand(
      _clientHandle,
      nodeId,
      endpointId,
      clusterId,
      commandId,
      tlv,
      port.sendPort.nativePort,
    );
    return done.future;
  }

  // ── Attribute subscriptions ──────────────────────────────────────────────

  /// Subscribe to attribute change reports. Returns a [MatterSubscription]
  /// once the subscription is established (0x08 received).
  Future<MatterSubscription> subscribeAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    final bridge = _requireBridge();
    final port = ReceivePort('matter.sub_attr');
    final established = Completer<MatterSubscription>();

    final subHandle = bridge.subscribeAttribute(
      _clientHandle,
      nodeId,
      endpointId,
      clusterId,
      attributeId,
      minIntervalSeconds,
      maxIntervalSeconds,
      port.sendPort.nativePort,
    );

    final sub = MatterSubscription(
      subHandle ?? Object(),
      (h) => bridge.subscriptionShutdown(h),
    );

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      sub.handleMessage(msg);
      switch (msg[0]) {
        case WireDiscriminator.subscriptionEstablished:
          if (!established.isCompleted) established.complete(sub);
        case WireDiscriminator.subscriptionTerminated:
          port.close();
          if (!established.isCompleted) {
            established.completeError(
              const MatterOperationException('Subscription terminated before establishment'),
            );
          }
        case WireDiscriminator.error:
          port.close();
          if (!established.isCompleted) {
            final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
            established.completeError(MatterOperationException(err.message));
          }
      }
    });

    return established.future;
  }

  // ── Event subscriptions ──────────────────────────────────────────────────

  /// Subscribe to event reports. Returns a [MatterEventSubscription] once
  /// the subscription is established.
  Future<MatterEventSubscription> subscribeEvent({
    required int endpointId,
    required int clusterId,
    required int eventId,
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    final bridge = _requireBridge();
    final port = ReceivePort('matter.sub_event');
    final established = Completer<MatterEventSubscription>();

    final subHandle = bridge.subscribeEvent(
      _clientHandle,
      nodeId,
      endpointId,
      clusterId,
      eventId,
      minIntervalSeconds,
      maxIntervalSeconds,
      port.sendPort.nativePort,
    );

    final sub = MatterEventSubscription(
      subHandle ?? Object(),
      (h) => bridge.subscriptionShutdown(h),
    );

    port.listen((dynamic msg) {
      if (msg is! Uint8List) return;
      sub.handleMessage(msg);
      switch (msg[0]) {
        case WireDiscriminator.subscriptionEstablished:
          if (!established.isCompleted) established.complete(sub);
        case WireDiscriminator.subscriptionTerminated:
          port.close();
          if (!established.isCompleted) {
            established.completeError(
              const MatterOperationException('Event subscription terminated before establishment'),
            );
          }
        case WireDiscriminator.error:
          port.close();
          if (!established.isCompleted) {
            final err = GlazeCodec.decode<MatterErrorPayload>(msg, 1);
            established.completeError(MatterOperationException(err.message));
          }
      }
    });

    return established.future;
  }

  // ── Groups cluster ───────────────────────────────────────────────────────

  /// Access the Groups cluster on a specific endpoint.
  /// Use this to add/remove the node from groups (unicast setup).
  MatterNodeGroups groups(int endpointId) {
    final bridge = _requireBridge();
    return MatterNodeGroups(_clientHandle, bridge, nodeId, endpointId);
  }

  // ── Internal ─────────────────────────────────────────────────────────────

  MatterBridgeAbi _requireBridge() {
    if (_bridge == null) {
      throw StateError(
        'MatterNode requires a bridge — use MatterClient.create() or '
        'MatterClient.createWithMock()',
      );
    }
    return _bridge!;
  }
}
