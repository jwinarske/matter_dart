// groups.dart — Groups cluster (0x0004) Dart API.
//
// The Groups cluster manages group membership on individual endpoints.
// This is the unicast setup layer — each device must be individually
// told to join a group before multicast commands will reach it.

/// Groups cluster ID.
const groupsClusterId = 0x0004;

/// GroupKeyManagement cluster ID.
const groupKeyManagementClusterId = 0x003F;

/// Groups cluster command IDs.
abstract final class GroupsCommand {
  static const int addGroup = 0x00;
  static const int viewGroup = 0x01;
  static const int getGroupMembership = 0x02;
  static const int removeGroup = 0x03;
  static const int removeAllGroups = 0x04;
  static const int addGroupIfIdentifying = 0x05;
}

/// GroupKeyManagement cluster command IDs.
abstract final class GroupKeyManagementCommand {
  static const int keySetWrite = 0x00;
  static const int keySetRead = 0x01;
  static const int keySetRemove = 0x03;
  static const int keySetReadAllIndices = 0x04;
}
