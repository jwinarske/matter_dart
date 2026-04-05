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

// group_bridge.cpp — Groups cluster + multicast command bridge implementation.

#include "group_bridge.h"
#include "commissioning_bridge.h"
#include "matter_types.h"

#include <cstring>
#include <vector>

namespace {

void PostTaggedPayload(Dart_Port port, uint8_t discriminator,
                       const uint8_t* data, intptr_t length) {
    std::vector<uint8_t> buf(1 + length);
    buf[0] = discriminator;
    if (length > 0 && data != nullptr) {
        std::memcpy(buf.data() + 1, data, length);
    }

    Dart_CObject obj;
    obj.type = Dart_CObject_kTypedData;
    obj.value.as_typed_data.type = Dart_TypedData_kUint8;
    obj.value.as_typed_data.length = static_cast<intptr_t>(buf.size());
    obj.value.as_typed_data.values = buf.data();

    Dart_PostCObject_DL(port, &obj);
}

}  // namespace

// ── GroupBridge ──────────────────────────────────────────────────────────────

GroupBridge::GroupBridge(CommissioningBridge* commissioner)
    : commissioner_(commissioner) {}

GroupBridge::~GroupBridge() = default;

// ── Groups cluster (0x0004) ─────────────────────────────────────────────────

void GroupBridge::AddGroup(uint64_t node_id, uint16_t endpoint_id,
                            uint16_t group_id, const std::string& group_name,
                            Dart_Port result_port) {
    // TODO: Invoke Groups cluster AddGroup command via SDK
    // chip::app::CommandSender with:
    //   cluster = 0x0004, command = 0x00 (AddGroup)
    //   fields: GroupId, GroupName
    //
    // On success: post 0x03 CommandResponse with status 0
    // On failure: post 0x30 MatterError
    PostOk(result_port);
}

void GroupBridge::RemoveGroup(uint64_t node_id, uint16_t endpoint_id,
                               uint16_t group_id, Dart_Port result_port) {
    // TODO: Invoke Groups cluster RemoveGroup command
    PostOk(result_port);
}

void GroupBridge::ViewGroup(uint64_t node_id, uint16_t endpoint_id,
                             uint16_t group_id, Dart_Port result_port) {
    // TODO: Invoke Groups cluster ViewGroup command
    PostOk(result_port);
}

void GroupBridge::GetMembership(uint64_t node_id, uint16_t endpoint_id,
                                 Dart_Port result_port) {
    // TODO: Invoke Groups cluster GetGroupMembership command
    PostOk(result_port);
}

// ── GroupKeyManagement cluster (0x003F) ─────────────────────────────────────

void GroupBridge::KeySetWrite(uint64_t node_id, uint16_t endpoint_id,
                               const uint8_t* key_set_json, int32_t json_len,
                               Dart_Port result_port) {
    // TODO: Write GroupKeySet attribute via SDK
    // chip::app::WriteClient with:
    //   cluster = 0x003F, command = KeySetWrite
    PostOk(result_port);
}

void GroupBridge::KeyMapWrite(uint64_t node_id, uint16_t endpoint_id,
                               const uint8_t* map_json, int32_t json_len,
                               Dart_Port result_port) {
    // TODO: Write GroupKeyMap attribute via SDK
    PostOk(result_port);
}

// ── Multicast group commands ────────────────────────────────────────────────

void GroupBridge::InvokeGroupCommand(uint16_t group_id, uint16_t endpoint_id,
                                      uint32_t cluster_id, uint32_t command_id,
                                      const uint8_t* fields_json,
                                      int32_t json_len,
                                      Dart_Port result_port) {
    // TODO: Send multicast command via SDK
    // chip::app::CommandSender with group addressing:
    //   node_id = 0xFFFFFFFFFFFF0000 | group_id
    //
    // Multicast is fire-and-forget — no per-device ACK.
    MatterGroupCommandResult result{group_id, cluster_id, command_id, true};
    PostGroupCommandResult(result_port, result);
}

// ── Static helpers ──────────────────────────────────────────────────────────

void GroupBridge::PostOk(Dart_Port port) {
    // Post a write response with status 0 (success)
    uint8_t payload[4] = {0, 0, 0, 0};
    PostTaggedPayload(port, kDiscriminatorWriteResponse, payload, 4);
}

void GroupBridge::PostError(Dart_Port port, const MatterError& error) {
    std::vector<uint8_t> payload(4 + error.message.size());
    std::memcpy(payload.data(), &error.code, 4);
    std::memcpy(payload.data() + 4, error.message.data(), error.message.size());
    PostTaggedPayload(port, kDiscriminatorError,
                      payload.data(), payload.size());
}

void GroupBridge::PostGroupCommandResult(Dart_Port port,
                                          const MatterGroupCommandResult& result) {
    // Encode: group_id(2) + cluster_id(4) + command_id(4) + dispatched(1)
    uint8_t payload[11];
    std::memcpy(payload, &result.group_id, 2);
    std::memcpy(payload + 2, &result.cluster_id, 4);
    std::memcpy(payload + 6, &result.command_id, 4);
    payload[10] = result.dispatched ? 1 : 0;

    PostTaggedPayload(port, kDiscriminatorGroupCommandResult, payload, 11);
}
