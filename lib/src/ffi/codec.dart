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

// codec.dart — Glaze wire protocol decoder/encoder for Matter bridge messages.

import 'dart:convert';
import 'dart:typed_data';

import '../commissioning.dart';
import '../exceptions.dart';
import '../matter_attribute.dart';
import '../tlv.dart';

/// Decodes discriminator-tagged glaze payloads from the C++ bridge.
class GlazeCodec {
  GlazeCodec._();

  /// Decode a typed payload from a wire-protocol message.
  /// [data] is the raw Uint8List from the ReceivePort.
  /// [offset] is the byte position after the discriminator byte.
  static T decode<T>(Uint8List data, int offset) {
    final payload = Uint8List.sublistView(data, offset);

    if (T == MatterErrorPayload) {
      return _decodeError(payload) as T;
    }
    if (T == CommissioningStageEvent) {
      return _decodeCommissionStage(payload) as T;
    }
    if (T == MatterNodeInfo) {
      return _decodeMatterNodeInfo(payload) as T;
    }
    if (T == AttributeReport) {
      return _decodeAttributeReport(payload) as T;
    }

    throw UnsupportedError('GlazeCodec.decode: unsupported type $T');
  }

  /// Encode a Dart object to JSON bytes for sending to the bridge.
  static Uint8List encode(Object value) {
    final json = jsonEncode(value);
    return Uint8List.fromList(utf8.encode(json));
  }

  // ── Internal decoders ────────────────────────────────────────────────────

  static MatterErrorPayload _decodeError(Uint8List payload) {
    if (payload.length < 4) {
      return const MatterErrorPayload(code: 0, message: 'Unknown error');
    }
    final bd = ByteData.sublistView(payload);
    final code = bd.getUint32(0, Endian.little);
    final message = payload.length > 4
        ? utf8.decode(payload.sublist(4))
        : 'Error code $code';
    return MatterErrorPayload(code: code, message: message);
  }

  static CommissioningStageEvent _decodeCommissionStage(Uint8List payload) {
    if (payload.length < 8) {
      return const CommissioningStageEvent(
        stageIndex: 0,
        stageCount: 0,
        stageName: 'Unknown',
      );
    }
    final bd = ByteData.sublistView(payload);
    final stageIndex = bd.getUint32(0, Endian.little);
    final stageCount = bd.getUint32(4, Endian.little);
    final stageName = payload.length > 8
        ? utf8.decode(payload.sublist(8))
        : 'Stage $stageIndex';
    return CommissioningStageEvent(
      stageIndex: stageIndex,
      stageCount: stageCount,
      stageName: stageName,
    );
  }

  static MatterNodeInfo _decodeMatterNodeInfo(Uint8List payload) {
    if (payload.length < 8) {
      return const MatterNodeInfo(nodeId: 0);
    }
    final bd = ByteData.sublistView(payload);
    final nodeId = bd.getUint64(0, Endian.little);
    return MatterNodeInfo(nodeId: nodeId);
  }

  static AttributeReport _decodeAttributeReport(Uint8List payload) {
    // Wire format (from TlvDecoder::DecodeToPayload):
    //   [node_id:8][endpoint_id:2][cluster_id:4][attribute_id:4]
    //   [data_version:4][tlv_data:N]
    if (payload.length < 22) {
      return const AttributeReport(
        nodeId: 0,
        endpointId: 0,
        clusterId: 0,
        attributeId: 0,
        value: null,
        dataVersion: 0,
      );
    }
    final bd = ByteData.sublistView(payload);
    final nodeId = bd.getUint64(0, Endian.little);
    final endpointId = bd.getUint16(8, Endian.little);
    final clusterId = bd.getUint32(10, Endian.little);
    final attributeId = bd.getUint32(14, Endian.little);
    final dataVersion = bd.getUint32(18, Endian.little);

    // Decode the TLV value that follows the 22-byte header.
    Object? value;
    if (payload.length > 22) {
      final tlvBytes = Uint8List.sublistView(payload, 22);
      value = TlvDecoder.decode(tlvBytes);
    }

    return AttributeReport(
      nodeId: nodeId,
      endpointId: endpointId,
      clusterId: clusterId,
      attributeId: attributeId,
      value: value,
      dataVersion: dataVersion,
    );
  }
}
