// matter_node.dart — A commissioned Matter device in the fabric.

import 'dart:async';
import 'dart:typed_data';

import 'commissioning.dart';
import 'matter_attribute.dart';
import 'matter_client.dart';
import 'matter_endpoint.dart';
import 'matter_group.dart';
import 'subscription.dart';

/// A commissioned Matter device.
class MatterNode {
  final Object _clientHandle;
  final MatterBridgeAbi? _bridge;
  final MatterNodeInfo info;

  MatterNode(this._clientHandle, this.info, [this._bridge]);

  int get nodeId => info.nodeId;

  /// Access a specific endpoint on this node.
  MatterEndpoint endpoint(int endpointId) =>
      MatterEndpoint(_clientHandle as dynamic, nodeId, endpointId);

  /// Read any attribute as raw TLV bytes.
  Future<AttributeReport> readAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
  }) async {
    // Requires native bridge connection
    throw UnimplementedError(
        'readAttribute requires native bridge connection');
  }

  /// Read all attributes on an endpoint/cluster (wildcard read).
  Future<List<AttributeReport>> readAttributeAll({
    required int endpointId,
    required int clusterId,
  }) async {
    throw UnimplementedError(
        'readAttributeAll requires native bridge connection');
  }

  /// Write an attribute value.
  Future<void> writeAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
    required Object value,
  }) async {
    throw UnimplementedError(
        'writeAttribute requires native bridge connection');
  }

  /// Subscribe to attribute change reports.
  Future<MatterSubscription> subscribeAttribute({
    required int endpointId,
    required int clusterId,
    required int attributeId,
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError(
        'subscribeAttribute requires native bridge connection');
  }

  /// Subscribe to event reports.
  Future<MatterEventSubscription> subscribeEvent({
    required int endpointId,
    required int clusterId,
    required int eventId,
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError(
        'subscribeEvent requires native bridge connection');
  }

  /// Access the Groups cluster on a specific endpoint.
  /// Use this to add/remove the node from groups (unicast setup).
  MatterNodeGroups groups(int endpointId) {
    if (_bridge == null) {
      throw UnimplementedError(
          'groups requires bridge — use MatterClient.createWithMock()');
    }
    return MatterNodeGroups(_clientHandle, _bridge!, nodeId, endpointId);
  }
}
