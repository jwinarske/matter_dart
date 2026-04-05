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

// subscription.dart — Live Matter attribute/event subscriptions.

import 'dart:async';
import 'dart:typed_data';

import 'ffi/codec.dart';
import 'ffi/types.dart';
import 'matter_attribute.dart';

/// A live Matter attribute subscription.
///
/// Reports arrive on [reports] as [AttributeReport] values. The stream
/// closes automatically when the Matter SDK terminates the subscription
/// (e.g. the device goes offline or [shutdown] is called).
///
/// ```dart
/// final sub = await node.endpoint(1).onOff.subscribeOnOff();
/// sub.reports.listen((r) {
///   print('OnOff: ${r.value}  (node ${r.nodeId} ep ${r.endpointId})');
/// });
/// // Later:
/// await sub.shutdown();
/// ```
class MatterSubscription {
  final Object _subHandle;
  final StreamController<AttributeReport> _ctrl = StreamController.broadcast();
  final void Function(Object) _shutdownFn;

  bool _active = true;

  Stream<AttributeReport> get reports => _ctrl.stream;
  bool get isActive => _active;

  MatterSubscription(this._subHandle, this._shutdownFn);

  /// Inject a wire-protocol message into this subscription.
  /// Used by MatterNode to forward messages from the ReceivePort.
  void handleMessage(Uint8List msg) {
    switch (msg[0]) {
      case WireDiscriminator.attributeReport:
        _ctrl.add(GlazeCodec.decode<AttributeReport>(msg, 1));
      case WireDiscriminator.subscriptionEstablished:
        // no-op: reports will now start arriving
        break;
      case WireDiscriminator.subscriptionTerminated:
        _active = false;
        _ctrl.close();
    }
  }

  /// Cancel this subscription.
  Future<void> shutdown() async {
    if (!_active) return;
    _active = false;
    _shutdownFn(_subHandle);
    await _ctrl.close();
  }
}

/// A live Matter event subscription.
class MatterEventSubscription {
  final Object _subHandle;
  final StreamController<EventReport> _ctrl = StreamController.broadcast();
  final void Function(Object) _shutdownFn;

  bool _active = true;

  Stream<EventReport> get events => _ctrl.stream;
  bool get isActive => _active;

  MatterEventSubscription(this._subHandle, this._shutdownFn);

  void handleMessage(Uint8List msg) {
    switch (msg[0]) {
      case WireDiscriminator.eventReport:
        // Minimal decode — event payload decoding
        _ctrl.add(
          const EventReport(
            nodeId: 0,
            endpointId: 0,
            clusterId: 0,
            eventId: 0,
            eventNumber: 0,
            priority: 0,
            timestampMs: 0,
            value: null,
          ),
        );
      case WireDiscriminator.subscriptionEstablished:
        break;
      case WireDiscriminator.subscriptionTerminated:
        _active = false;
        _ctrl.close();
    }
  }

  Future<void> shutdown() async {
    if (!_active) return;
    _active = false;
    _shutdownFn(_subHandle);
    await _ctrl.close();
  }
}

/// A single event report from a Matter device.
class EventReport {
  final int nodeId;
  final int endpointId;
  final int clusterId;
  final int eventId;
  final int eventNumber;
  final int priority;
  final int timestampMs;
  final Object? value;

  const EventReport({
    required this.nodeId,
    required this.endpointId,
    required this.clusterId,
    required this.eventId,
    required this.eventNumber,
    required this.priority,
    required this.timestampMs,
    required this.value,
  });
}
