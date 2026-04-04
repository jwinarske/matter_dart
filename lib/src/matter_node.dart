// matter_node.dart — A commissioned Matter device in the fabric.

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'commissioning.dart';
import 'ffi/codec.dart';
import 'ffi/types.dart';
import 'matter_attribute.dart';
import 'matter_endpoint.dart';

/// A commissioned Matter device.
class MatterNode {
  final Pointer<Void> _clientHandle;
  final MatterNodeInfo info;

  MatterNode(this._clientHandle, this.info);

  int get nodeId => info.nodeId;

  /// Access a specific endpoint on this node.
  MatterEndpoint endpoint(int endpointId) =>
      MatterEndpoint(_clientHandle, nodeId, endpointId);

  /// Read any attribute as raw TLV bytes.
  Future<AttributeReport> readAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
  }) async {
    // Full implementation in PR 5
    throw UnimplementedError('readAttribute not yet implemented');
  }

  /// Read all attributes on an endpoint/cluster (wildcard read).
  Future<List<AttributeReport>> readAttributeAll({
    required int endpointId,
    required int clusterId,
  }) async {
    // Full implementation in PR 5
    throw UnimplementedError('readAttributeAll not yet implemented');
  }

  /// Write an attribute value.
  Future<void> writeAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
    required Object value,
  }) async {
    // Full implementation in PR 5
    throw UnimplementedError('writeAttribute not yet implemented');
  }
}
