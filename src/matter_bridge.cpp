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

// matter_bridge.cpp — C ABI entry points for the Matter bridge.
//
// This file implements the C ABI declared in matter_bridge.h.
// Each function delegates to the appropriate C++ bridge class
// (CommissioningBridge, etc.) and manages the opaque handle lifetime.

#include "matter_bridge.h"
#include "commissioning_bridge.h"
#include "matter_types.h"

#include <cstring>
#include <map>
#include <mutex>
#include <string>
#include <vector>

// ── Global state ─────────────────────────────────────────────────────────────

static bool g_initialized = false;

// ── Bridge init ──────────────────────────────────────────────────────────────

void matter_bridge_init(void* dart_api_dl_data) {
    if (g_initialized) return;
    Dart_InitializeApiDL(dart_api_dl_data);
    g_initialized = true;
}

// ── Controller lifecycle ─────────────────────────────────────────────────────

void* matter_controller_create(Dart_Port events_port,
                                const char* storage_path) {
    auto* bridge = new CommissioningBridge(events_port,
                                           std::string(storage_path));
    return static_cast<void*>(bridge);
}

void matter_controller_destroy(void* handle) {
    if (handle == nullptr) return;
    auto* bridge = static_cast<CommissioningBridge*>(handle);
    delete bridge;
}

// ── Commissioning ────────────────────────────────────────────────────────────

void matter_commission(void* handle, uint64_t node_id,
                        const char* setup_payload,
                        Dart_Port result_port) {
    auto* bridge = static_cast<CommissioningBridge*>(handle);
    bridge->Commission(node_id, std::string(setup_payload), result_port);
}

void matter_unpair(void* handle, uint64_t node_id, Dart_Port result_port) {
    auto* bridge = static_cast<CommissioningBridge*>(handle);
    bridge->Unpair(node_id, result_port);
}

// ── Attribute reads ──────────────────────────────────────────────────────────

void matter_read_attribute(void* handle, uint64_t node_id,
                            uint16_t endpoint_id,
                            uint32_t cluster_id,
                            uint32_t attribute_id,
                            Dart_Port result_port) {
    // TODO: Implement via ReadClient in PR 5
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)cluster_id; (void)attribute_id; (void)result_port;
}

// ── Attribute writes ─────────────────────────────────────────────────────────

void matter_write_attribute(void* handle, uint64_t node_id,
                             uint16_t endpoint_id,
                             uint32_t cluster_id,
                             uint32_t attribute_id,
                             const uint8_t* tlv_buf, int32_t tlv_len,
                             Dart_Port result_port) {
    // TODO: Implement via WriteClient in PR 5
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)cluster_id; (void)attribute_id;
    (void)tlv_buf; (void)tlv_len; (void)result_port;
}

// ── Command invocation ───────────────────────────────────────────────────────

void matter_invoke_command(void* handle, uint64_t node_id,
                            uint16_t endpoint_id,
                            uint32_t cluster_id,
                            uint32_t command_id,
                            const uint8_t* fields_json, int32_t json_len,
                            Dart_Port result_port) {
    // TODO: Implement via CommandSender in PR 5
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)cluster_id; (void)command_id;
    (void)fields_json; (void)json_len; (void)result_port;
}

// ── Subscriptions ────────────────────────────────────────────────────────────

void* matter_subscribe_attribute(void* handle, uint64_t node_id,
                                  uint16_t endpoint_id,
                                  uint32_t cluster_id,
                                  uint32_t attribute_id,
                                  uint16_t min_interval_s,
                                  uint16_t max_interval_s,
                                  Dart_Port reports_port) {
    // TODO: Implement via ReadClient subscription in PR 5
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)cluster_id; (void)attribute_id;
    (void)min_interval_s; (void)max_interval_s; (void)reports_port;
    return nullptr;
}

void matter_subscription_shutdown(void* sub_handle) {
    // TODO: Implement in PR 5
    (void)sub_handle;
}

// ── Event subscriptions ──────────────────────────────────────────────────────

void* matter_subscribe_event(void* handle, uint64_t node_id,
                              uint16_t endpoint_id,
                              uint32_t cluster_id,
                              uint32_t event_id,
                              uint16_t min_interval_s,
                              uint16_t max_interval_s,
                              Dart_Port events_port) {
    // TODO: Implement in PR 5
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)cluster_id; (void)event_id;
    (void)min_interval_s; (void)max_interval_s; (void)events_port;
    return nullptr;
}

// ── Groups cluster ───────────────────────────────────────────────────────────

void matter_groups_add_group(void* handle, uint64_t node_id,
                              uint16_t endpoint_id,
                              uint16_t group_id, const char* group_name,
                              Dart_Port result_port) {
    // TODO: Implement in PR 6
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)group_id; (void)group_name; (void)result_port;
}

void matter_groups_remove_group(void* handle, uint64_t node_id,
                                 uint16_t endpoint_id,
                                 uint16_t group_id,
                                 Dart_Port result_port) {
    // TODO: Implement in PR 6
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)group_id; (void)result_port;
}

void matter_groups_view_group(void* handle, uint64_t node_id,
                               uint16_t endpoint_id,
                               uint16_t group_id,
                               Dart_Port result_port) {
    // TODO: Implement in PR 6
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)group_id; (void)result_port;
}

void matter_groups_get_membership(void* handle, uint64_t node_id,
                                   uint16_t endpoint_id,
                                   Dart_Port result_port) {
    // TODO: Implement in PR 6
    (void)handle; (void)node_id; (void)endpoint_id; (void)result_port;
}

// ── GroupKeyManagement cluster ───────────────────────────────────────────────

void matter_group_key_set_write(void* handle, uint64_t node_id,
                                 uint16_t endpoint_id,
                                 const uint8_t* key_set_json, int32_t json_len,
                                 Dart_Port result_port) {
    // TODO: Implement in PR 6
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)key_set_json; (void)json_len; (void)result_port;
}

void matter_group_key_map_write(void* handle, uint64_t node_id,
                                 uint16_t endpoint_id,
                                 const uint8_t* map_json, int32_t json_len,
                                 Dart_Port result_port) {
    // TODO: Implement in PR 6
    (void)handle; (void)node_id; (void)endpoint_id;
    (void)map_json; (void)json_len; (void)result_port;
}

// ── Multicast group commands ─────────────────────────────────────────────────

void matter_group_invoke_command(void* handle,
                                  uint16_t group_id,
                                  uint16_t endpoint_id,
                                  uint32_t cluster_id,
                                  uint32_t command_id,
                                  const uint8_t* fields_json, int32_t json_len,
                                  Dart_Port result_port) {
    // TODO: Implement in PR 6
    (void)handle; (void)group_id; (void)endpoint_id;
    (void)cluster_id; (void)command_id;
    (void)fields_json; (void)json_len; (void)result_port;
}
