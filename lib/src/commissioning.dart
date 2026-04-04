// commissioning.dart — Commissioning types.

/// A commissioning progress event from the bridge.
class CommissioningStageEvent {
  final int stageIndex;
  final int stageCount;
  final String stageName;

  const CommissioningStageEvent({
    required this.stageIndex,
    required this.stageCount,
    required this.stageName,
  });

  @override
  String toString() =>
      'CommissioningStageEvent($stageIndex/$stageCount: $stageName)';
}

/// Basic node information returned after commissioning.
class MatterNodeInfo {
  final int nodeId;
  final int vendorId;
  final int productId;
  final String deviceName;

  const MatterNodeInfo({
    required this.nodeId,
    this.vendorId = 0,
    this.productId = 0,
    this.deviceName = '',
  });
}
