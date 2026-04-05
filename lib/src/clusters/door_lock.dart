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

// door_lock.dart — Door Lock cluster (0x0101) typed accessor.

import '../matter_cluster.dart';
import '../subscription.dart';

/// Door Lock cluster accessor for a specific endpoint.
class DoorLockCluster extends MatterCluster {
  static const clusterId = 0x0101;

  // Attributes
  static const _attrLockState = 0x0000;
  static const _attrLockType = 0x0001;
  static const _attrActuatorEnabled = 0x0002;

  // Commands
  static const _cmdLockDoor = 0x00;
  static const _cmdUnlockDoor = 0x01;
  static const _cmdUnlockWithTimeout = 0x03;

  DoorLockCluster(super.clientHandle, super.nodeId, super.endpointId);

  /// Read the current lock state.
  /// Returns: 0=NotFullyLocked, 1=Locked, 2=Unlocked, 3=Unlatched.
  Future<int> readLockState() async {
    throw UnimplementedError('readLockState requires bridge connection');
  }

  /// Send the LockDoor command.
  /// [pinCode] is optional and depends on the lock's RequirePINforRemoteOperation.
  Future<void> lockDoor({String? pinCode}) async {
    throw UnimplementedError('lockDoor requires bridge connection');
  }

  /// Send the UnlockDoor command.
  Future<void> unlockDoor({String? pinCode}) async {
    throw UnimplementedError('unlockDoor requires bridge connection');
  }

  /// Send UnlockWithTimeout — auto-relocks after [timeoutSeconds].
  Future<void> unlockWithTimeout({
    required int timeoutSeconds,
    String? pinCode,
  }) async {
    throw UnimplementedError(
        'unlockWithTimeout requires bridge connection');
  }

  /// Subscribe to lock state changes.
  Future<MatterSubscription> subscribeLockState({
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError(
        'subscribeLockState requires bridge connection');
  }
}

/// Door Lock cluster operations on a Matter group.
class GroupDoorLock {
  final dynamic _group;
  static const _clusterId = 0x0101;
  static const _cmdLockDoor = 0x00;
  static const _cmdUnlockDoor = 0x01;

  GroupDoorLock(this._group);

  Future<void> lockDoor({required int endpoint}) =>
      _group.invokeCommand(
          endpoint: endpoint, clusterId: _clusterId, commandId: _cmdLockDoor);

  Future<void> unlockDoor({required int endpoint}) =>
      _group.invokeCommand(
          endpoint: endpoint, clusterId: _clusterId, commandId: _cmdUnlockDoor);
}
