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

// matter_endpoint.dart — Endpoint accessor on a commissioned node.

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'exceptions.dart';
import 'ffi/codec.dart';
import 'ffi/types.dart';
import 'matter_attribute.dart';
import 'matter_client.dart';

/// A specific endpoint on a Matter node.
///
/// Provides raw attribute read access. For typed cluster operations use the
/// cluster accessor classes (e.g. [OnOffCluster], [LevelControlCluster]).
class MatterEndpoint {
  final Object _clientHandle;
  final int nodeId;
  final int endpointId;
  final MatterBridgeAbi? _bridge;

  MatterEndpoint(this._clientHandle, this.nodeId, this.endpointId,
      [this._bridge]);

  /// Read a single attribute on this endpoint.
  Future<AttributeReport> readAttribute({
    required int clusterId,
    required int attributeId,
  }) async {
    if (_bridge == null) {
      throw StateError('readAttribute requires a bridge connection');
    }
    final port = ReceivePort('matter.ep_read_attr');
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

    _bridge!.readAttribute(
      _clientHandle,
      nodeId,
      endpointId,
      clusterId,
      attributeId,
      port.sendPort.nativePort,
    );
    return done.future;
  }
}
