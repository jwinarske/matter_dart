// matter_endpoint.dart — Endpoint accessor on a commissioned node.

import 'dart:ffi';

import 'matter_attribute.dart';
import 'matter_node.dart';

/// A specific endpoint on a Matter node.
///
/// Provides access to typed cluster accessors and raw attribute operations.
class MatterEndpoint {
  final Pointer<Void> _clientHandle;
  final int nodeId;
  final int endpointId;

  MatterEndpoint(this._clientHandle, this.nodeId, this.endpointId);

  /// Read any attribute as an [AttributeReport].
  Future<AttributeReport> readAttribute({
    required int clusterId,
    required int attributeId,
  }) async {
    // Delegates to MatterNode — implemented in PR 5
    throw UnimplementedError('readAttribute not yet implemented');
  }
}
