/*
 *
 *    Copyright (c) 2026 Joel Winarske
 *
 *    Licensed under the Apache License, Version 2.0 (the "License");
 *    you may not use this file except in compliance with the License.
 *    You may obtain a copy of the License at
 *
 *        http://www.apache.org/licenses/LICENSE-2.0
 *
 *    Unless required by applicable law or agreed to in writing, software
 *    distributed under the License is distributed on an "AS IS" BASIS,
 *    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 *    See the License for the specific language governing permissions and
 *    limitations under the License.
 */

// group_bridge.h — Groups cluster + multicast command bridge.
//
// Wraps the Matter SDK's Groups cluster (0x0004), GroupKeyManagement
// cluster (0x003F), and multicast command delivery for group operations.
//
// Group setup is unicast (one command per device). Multicast delivery
// sends a single IPv6 multicast packet to all group members.

#pragma once

#include "dart_api_dl.h"
#include "matter_types.h"

#include <cstdint>
#include <string>
#include <vector>

// Forward declaration
class CommissioningBridge;

class GroupBridge {
public:
    explicit GroupBridge(CommissioningBridge* commissioner);
    ~GroupBridge();

    // ── Groups cluster (0x0004) — unicast per-device setup ───────────────────

    /// Add a device to a group. Sends unicast AddGroup command.
    void AddGroup(uint64_t node_id, uint16_t endpoint_id,
                  uint16_t group_id, const std::string& group_name,
                  Dart_Port result_port);

    /// Remove a device from a group.
    void RemoveGroup(uint64_t node_id, uint16_t endpoint_id,
                     uint16_t group_id, Dart_Port result_port);

    /// View group info on a device.
    void ViewGroup(uint64_t node_id, uint16_t endpoint_id,
                   uint16_t group_id, Dart_Port result_port);

    /// Get all group memberships on a device endpoint.
    void GetMembership(uint64_t node_id, uint16_t endpoint_id,
                       Dart_Port result_port);

    // ── GroupKeyManagement cluster (0x003F) ──────────────────────────────────

    /// Write a group key set to a node.
    void KeySetWrite(uint64_t node_id, uint16_t endpoint_id,
                     const uint8_t* key_set_json, int32_t json_len,
                     Dart_Port result_port);

    /// Write the group key map (group_id → key_set_id binding) to a node.
    void KeyMapWrite(uint64_t node_id, uint16_t endpoint_id,
                     const uint8_t* map_json, int32_t json_len,
                     Dart_Port result_port);

    // ── Multicast group commands ─────────────────────────────────────────────

    /// Send a cluster command to all devices in a group via IPv6 multicast.
    /// The group must be configured on all target devices and a shared key
    /// must be installed before multicast commands will be accepted.
    void InvokeGroupCommand(uint16_t group_id, uint16_t endpoint_id,
                            uint32_t cluster_id, uint32_t command_id,
                            const uint8_t* fields_json, int32_t json_len,
                            Dart_Port result_port);

private:
    CommissioningBridge* commissioner_;

    static void PostOk(Dart_Port port);
    static void PostError(Dart_Port port, const MatterError& error);
    static void PostGroupCommandResult(Dart_Port port,
                                        const MatterGroupCommandResult& result);
};
