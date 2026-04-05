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

// window_covering.dart — Window Covering cluster (0x0102) typed accessor.

import '../matter_cluster.dart';
import '../subscription.dart';

/// Window Covering cluster accessor for a specific endpoint.
class WindowCoveringCluster extends MatterCluster {
  static const clusterId = 0x0102;

  // Attributes
  static const _attrCurrentPositionLiftPercent100ths = 0x000E;
  static const _attrCurrentPositionTiltPercent100ths = 0x000F;
  static const _attrOperationalStatus = 0x000A;

  // Commands
  static const _cmdUpOrOpen = 0x00;
  static const _cmdDownOrClose = 0x01;
  static const _cmdStopMotion = 0x02;
  static const _cmdGoToLiftPercentage = 0x05;
  static const _cmdGoToTiltPercentage = 0x08;

  WindowCoveringCluster(super.clientHandle, super.nodeId, super.endpointId);

  /// Read current lift position in 100ths of a percent (0–10000).
  Future<int> readCurrentPositionLiftPercent() async {
    throw UnimplementedError(
        'readCurrentPositionLiftPercent requires bridge connection');
  }

  /// Read operational status bitmask.
  Future<int> readOperationalStatus() async {
    throw UnimplementedError(
        'readOperationalStatus requires bridge connection');
  }

  /// Open the covering (move up).
  Future<void> upOrOpen() async {
    throw UnimplementedError('upOrOpen requires bridge connection');
  }

  /// Close the covering (move down).
  Future<void> downOrClose() async {
    throw UnimplementedError('downOrClose requires bridge connection');
  }

  /// Stop any ongoing motion.
  Future<void> stopMotion() async {
    throw UnimplementedError('stopMotion requires bridge connection');
  }

  /// Move to a specific lift percentage (0–10000, in 100ths of percent).
  /// 0 = fully open, 10000 = fully closed.
  Future<void> goToLiftPercentage({
    required int liftPercent100ths,
  }) async {
    if (liftPercent100ths < 0 || liftPercent100ths > 10000) {
      throw ArgumentError.value(liftPercent100ths, 'liftPercent100ths',
          'Must be 0–10000');
    }
    throw UnimplementedError(
        'goToLiftPercentage requires bridge connection');
  }

  /// Subscribe to lift position changes.
  Future<MatterSubscription> subscribeCurrentPositionLift({
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError(
        'subscribeCurrentPositionLift requires bridge connection');
  }
}

/// Window Covering cluster operations on a Matter group.
class GroupWindowCovering {
  final dynamic _group;
  static const _clusterId = 0x0102;
  static const _cmdUpOrOpen = 0x00;
  static const _cmdDownOrClose = 0x01;
  static const _cmdStopMotion = 0x02;

  GroupWindowCovering(this._group);

  Future<void> upOrOpen({required int endpoint}) =>
      _group.invokeCommand(
          endpoint: endpoint, clusterId: _clusterId, commandId: _cmdUpOrOpen);

  Future<void> downOrClose({required int endpoint}) =>
      _group.invokeCommand(
          endpoint: endpoint, clusterId: _clusterId,
          commandId: _cmdDownOrClose);

  Future<void> stopMotion({required int endpoint}) =>
      _group.invokeCommand(
          endpoint: endpoint, clusterId: _clusterId,
          commandId: _cmdStopMotion);
}
