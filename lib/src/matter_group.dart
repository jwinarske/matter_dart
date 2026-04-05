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

// matter_group.dart — Multicast group command delivery.
//
// MatterGroup wraps multicast group command delivery.
// Group commands are sent via IPv6 multicast to all devices that:
//   1. Have been added to the group via AddGroup (unicast, per device)
//   2. Share the same group key (installed via GroupKeyManagement, per device)
//   3. Have a matching group key map entry (group_id → key_set_id)
//
// Multicast has no per-device ACK — the command is fire-and-forget.

import 'dart:async';

import 'clusters/color_control.dart';
import 'clusters/door_lock.dart';
import 'clusters/thermostat.dart';
import 'clusters/window_covering.dart';
import 'ffi/types.dart';
import 'matter_client.dart';
import 'tlv.dart';

/// A Matter group for multicast command delivery.
///
/// ```dart
/// final group = client.group(groupId: 0x01);
/// await group.onOff.toggle(endpoint: 1);
/// ```
class MatterGroup {
  final Object _clientHandle;
  final MatterBridgeAbi _bridge;
  final int groupId;

  MatterGroup(this._clientHandle, this._bridge, this.groupId);

  // ── Typed cluster accessors ───────────────────────────────────────────────

  GroupOnOff get onOff => GroupOnOff._(this);
  GroupLevelControl get levelControl => GroupLevelControl._(this);
  GroupColorControl get colorControl => GroupColorControl(this);
  GroupDoorLock get doorLock => GroupDoorLock(this);
  GroupThermostat get thermostat => GroupThermostat(this);
  GroupWindowCovering get windowCovering => GroupWindowCovering(this);

  // ── Raw multicast command ─────────────────────────────────────────────────

  /// Send a cluster command to all members of this group via multicast.
  /// [endpoint] is the endpoint on each device that hosts the cluster.
  /// [fields] are TLV-encoded by [TlvEncoder] — pass an empty map for
  /// no-argument commands.
  /// Returns once the multicast packet is dispatched (not delivered to all).
  Future<void> invokeCommand({
    required int endpoint,
    required int clusterId,
    required int commandId,
    Map<String, Object?> fields = const {},
  }) async {
    final tlv = TlvEncoder.encode(fields);
    _bridge.groupInvokeCommand(
      _clientHandle,
      groupId,
      endpoint,
      clusterId,
      commandId,
      tlv,
      0,
    );
  }
}

/// On/Off cluster operations on a Matter group.
class GroupOnOff {
  final MatterGroup _group;
  static const _clusterId = 0x0006;
  static const _cmdOn = 0x01;
  static const _cmdOff = 0x00;
  static const _cmdToggle = 0x02;

  GroupOnOff._(this._group);

  Future<void> on({required int endpoint}) => _group.invokeCommand(
    endpoint: endpoint,
    clusterId: _clusterId,
    commandId: _cmdOn,
  );

  Future<void> off({required int endpoint}) => _group.invokeCommand(
    endpoint: endpoint,
    clusterId: _clusterId,
    commandId: _cmdOff,
  );

  Future<void> toggle({required int endpoint}) => _group.invokeCommand(
    endpoint: endpoint,
    clusterId: _clusterId,
    commandId: _cmdToggle,
  );
}

/// Level Control cluster operations on a Matter group.
class GroupLevelControl {
  final MatterGroup _group;
  static const _clusterId = 0x0008;
  static const _cmdMoveToLevel = 0x00;

  GroupLevelControl._(this._group);

  Future<void> moveToLevel({
    required int endpoint,
    required int level,
    int transitionTime = 0,
    int optionsMask = 0,
    int optionsOverride = 0,
  }) => _group.invokeCommand(
    endpoint: endpoint,
    clusterId: _clusterId,
    commandId: _cmdMoveToLevel,
    fields: {
      'Level': level,
      'TransitionTime': transitionTime,
      'OptionsMask': optionsMask,
      'OptionsOverride': optionsOverride,
    },
  );
}

/// Per-node group membership management (unicast setup).
///
/// Accessed via `node.groups(endpointId)`.
class MatterNodeGroups {
  final Object _clientHandle;
  final MatterBridgeAbi _bridge;
  final int _nodeId;
  final int _endpointId;

  MatterNodeGroups(
    this._clientHandle,
    this._bridge,
    this._nodeId,
    this._endpointId,
  );

  /// Add this node to a group. Sends unicast AddGroup command.
  Future<void> addGroup({required int groupId, required String name}) async {
    _bridge.groupsAddGroup(
      _clientHandle,
      _nodeId,
      _endpointId,
      groupId,
      name,
      0,
    );
  }

  /// Remove this node from a group.
  Future<void> removeGroup({required int groupId}) async {
    _bridge.groupsRemoveGroup(_clientHandle, _nodeId, _endpointId, groupId, 0);
  }

  /// View group info on this node.
  Future<void> viewGroup({required int groupId}) async {
    _bridge.groupsViewGroup(_clientHandle, _nodeId, _endpointId, groupId, 0);
  }

  /// Get all group memberships on this endpoint.
  Future<GroupMembershipResponse> getGroupMembership() async {
    _bridge.groupsGetMembership(_clientHandle, _nodeId, _endpointId, 0);
    // In production, this would await the response from the bridge.
    // For now, return a placeholder.
    return const GroupMembershipResponse(capacity: 0, groupIds: []);
  }
}
