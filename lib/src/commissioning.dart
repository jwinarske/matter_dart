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
