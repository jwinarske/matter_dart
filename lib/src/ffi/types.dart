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

// types.dart — Dart-side type definitions mirroring C++ matter_types.h.
//
// These types represent the wire protocol payloads decoded by GlazeCodec.

/// Wire protocol discriminator bytes.
abstract final class WireDiscriminator {
  static const int attributeReport = 0x01;
  static const int eventReport = 0x02;
  static const int commandResponse = 0x03;
  static const int writeResponse = 0x04;
  static const int commissionStage = 0x05;
  static const int nodeAdded = 0x06;
  static const int nodeRemoved = 0x07;
  static const int subscriptionEstablished = 0x08;
  static const int subscriptionTerminated = 0x09;
  static const int groupCommandResult = 0x20;
  static const int error = 0x30;
  static const int sentinel = 0xFF;
}

/// Security policy for group keys.
enum GroupKeySecurityPolicy {
  trustFirst,
  cacheAndSync,
}

/// A group key set installed on a node via GroupKeyManagement cluster.
class GroupKeySet {
  final int groupKeySetId;
  final GroupKeySecurityPolicy securityPolicy;
  final String epochKey0;
  final int epochStartTime0;
  final String? epochKey1;
  final int? epochStartTime1;
  final String? epochKey2;
  final int? epochStartTime2;

  const GroupKeySet({
    required this.groupKeySetId,
    required this.securityPolicy,
    required this.epochKey0,
    required this.epochStartTime0,
    this.epochKey1,
    this.epochStartTime1,
    this.epochKey2,
    this.epochStartTime2,
  });

  Map<String, Object?> toWire() => {
    'GroupKeySetId': groupKeySetId,
    'SecurityPolicy': securityPolicy.index,
    'EpochKey0': epochKey0,
    'EpochStartTime0': epochStartTime0,
    if (epochKey1 != null) 'EpochKey1': epochKey1,
    if (epochStartTime1 != null) 'EpochStartTime1': epochStartTime1,
    if (epochKey2 != null) 'EpochKey2': epochKey2,
    if (epochStartTime2 != null) 'EpochStartTime2': epochStartTime2,
  };
}

/// A group key map entry binding a group ID to a key set.
class GroupKeyMapEntry {
  final int groupId;
  final int groupKeySetId;

  const GroupKeyMapEntry({
    required this.groupId,
    required this.groupKeySetId,
  });

  Map<String, Object> toWire() => {
    'GroupId': groupId,
    'GroupKeySetId': groupKeySetId,
  };
}

/// Access control privilege levels.
enum AccessControlPrivilege {
  view,
  proxyView,
  operate,
  manage,
  administer,
}

/// Access control authentication modes.
enum AccessControlAuthMode {
  pase,
  case_,
  group,
}

/// An access control entry for a node.
class AccessControlEntry {
  final AccessControlPrivilege privilege;
  final AccessControlAuthMode authMode;
  final List<int>? subjects;

  const AccessControlEntry({
    required this.privilege,
    required this.authMode,
    this.subjects,
  });

  Map<String, Object?> toWire() => {
    'Privilege': privilege.index + 1,
    'AuthMode': authMode.index + 1,
    'Subjects': subjects,
    'Targets': null,
  };
}

/// Group membership response from GetGroupMembership.
class GroupMembershipResponse {
  final int capacity;
  final List<int> groupIds;

  const GroupMembershipResponse({
    required this.capacity,
    required this.groupIds,
  });
}
