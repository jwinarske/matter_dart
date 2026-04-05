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
