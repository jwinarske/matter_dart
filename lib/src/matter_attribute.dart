// matter_attribute.dart — Attribute report type.

/// A single attribute report from a Matter device.
class AttributeReport {
  final int nodeId;
  final int endpointId;
  final int clusterId;
  final int attributeId;

  /// TLV-decoded value as a Dart object (int, bool, String, List, Map).
  final Object? value;
  final int dataVersion;

  const AttributeReport({
    required this.nodeId,
    required this.endpointId,
    required this.clusterId,
    required this.attributeId,
    required this.value,
    required this.dataVersion,
  });

  @override
  String toString() =>
      'AttributeReport(node=0x${nodeId.toRadixString(16)}, '
      'ep=$endpointId, cluster=0x${clusterId.toRadixString(16)}, '
      'attr=0x${attributeId.toRadixString(16)}, value=$value)';
}
