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

// level_control.dart — Level Control cluster (0x0008) typed accessor.

import '../matter_attribute.dart';
import '../matter_cluster.dart';
import '../subscription.dart';

/// Level Control cluster accessor for a specific endpoint.
class LevelControlCluster extends MatterCluster {
  static const clusterId = 0x0008;
  static const _attrCurrentLevel = 0x0000;
  static const _attrMinLevel = 0x0002;
  static const _attrMaxLevel = 0x0003;

  static const _cmdMoveToLevel = 0x00;
  static const _cmdMove = 0x01;
  static const _cmdStep = 0x02;
  static const _cmdStop = 0x03;

  LevelControlCluster(super.clientHandle, super.nodeId, super.endpointId);

  /// Read the current level (0–254).
  Future<int> readCurrentLevel() async {
    throw UnimplementedError('readCurrentLevel requires bridge connection');
  }

  /// Move to a specific level.
  /// [level] must be 0–254. [transitionTime] is in 1/10th seconds.
  Future<void> moveToLevel({
    required int level,
    int transitionTime = 0,
    int optionsMask = 0,
    int optionsOverride = 0,
  }) async {
    if (level < 0 || level > 254) {
      throw ArgumentError.value(level, 'level', 'Must be 0–254');
    }
    throw UnimplementedError('moveToLevel requires bridge connection');
  }

  /// Subscribe to current level changes.
  Future<MatterSubscription> subscribeCurrentLevel({
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError(
        'subscribeCurrentLevel requires bridge connection');
  }
}
