// matter_cluster.dart — Base for typed cluster accessors.

import 'dart:ffi';

/// Base class for typed cluster accessors on an endpoint.
abstract class MatterCluster {
  final Pointer<Void> clientHandle;
  final int nodeId;
  final int endpointId;

  MatterCluster(this.clientHandle, this.nodeId, this.endpointId);
}
