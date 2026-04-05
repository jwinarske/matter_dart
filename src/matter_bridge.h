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

// matter_bridge.h — C ABI exported to Dart FFI.
//
// All operations are asynchronous. Results arrive on ports as
// discriminator-tagged glaze payloads.
//
// Threading: The Matter SDK runs on its own event loop thread.
// All callbacks from the SDK call Dart_PostCObject_DL to deliver
// results to Dart ReceivePorts. Dart FFI entry points are called
// from the Dart isolate thread — they enqueue work on the Matter
// event loop via chip::DeviceLayer::PlatformMgr().ScheduleWork().
//
// Wire protocol — discriminator bytes:
//   0x01 = MatterAttributeReport
//   0x02 = MatterEventReport
//   0x03 = MatterCommandResponse
//   0x04 = MatterWriteResponse
//   0x05 = MatterCommissionStage
//   0x06 = MatterNodeAdded
//   0x07 = MatterNodeRemoved
//   0x08 = MatterSubscriptionEstablished
//   0x09 = MatterSubscriptionTerminated
//   0x20 = MatterGroupCommandResult
//   0x30 = MatterError
//   0xFF = sentinel (stream done)

#pragma once
#include "dart_api_dl.h"
#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Must be called once before any other function.
void matter_bridge_init(void* dart_api_dl_data);

// ── Controller lifecycle ─────────────────────────────────────────────────────
// events_port receives: 0x06 NodeAdded, 0x07 NodeRemoved, commissioning events.
void* matter_controller_create(Dart_Port events_port,
                                const char* storage_path);
void  matter_controller_destroy(void* handle);

// ── Commissioning ──────────────��──────────────────────────────���──────────────
// setup_payload: QR code (MT:...) or manual pairing code (11-digit)
// result_port: receives 0x05 MatterCommissionStage stream, then 0x06 NodeAdded
//              or 0x30 MatterError.
void matter_commission(void* handle, uint64_t node_id,
                        const char* setup_payload,
                        Dart_Port result_port);

void matter_unpair(void* handle, uint64_t node_id, Dart_Port result_port);

// ── Attribute reads ──────��───────────────────────────────────────────────────
// result_port: receives 0x01 MatterAttributeReport per attribute, then 0xFF.
// endpoint=0xFFFF -> wildcard. cluster_id=0xFFFFFFFF -> wildcard.
// attribute_id=0xFFFFFFFF -> wildcard.
void matter_read_attribute(void* handle, uint64_t node_id,
                            uint16_t endpoint_id,
                            uint32_t cluster_id,
                            uint32_t attribute_id,
                            Dart_Port result_port);

// ── Attribute writes ────────────────────────────────────────────��────────────
// tlv_buf: TLV-encoded attribute value (matches Matter spec encoding)
// result_port: receives 0x04 MatterWriteResponse or 0x30 MatterError.
void matter_write_attribute(void* handle, uint64_t node_id,
                             uint16_t endpoint_id,
                             uint32_t cluster_id,
                             uint32_t attribute_id,
                             const uint8_t* tlv_buf, int32_t tlv_len,
                             Dart_Port result_port);

// ── Command invocation ─────────────��──────────────────────────��──────────────
// fields_json: glaze-encoded command fields (bridge decodes to TLV internally)
// result_port: receives 0x03 MatterCommandResponse or 0x30 MatterError.
void matter_invoke_command(void* handle, uint64_t node_id,
                            uint16_t endpoint_id,
                            uint32_t cluster_id,
                            uint32_t command_id,
                            const uint8_t* fields_json, int32_t json_len,
                            Dart_Port result_port);

// ── Subscriptions ────────────────────────────────────────────────��───────────
// Returns subscription handle. reports_port receives 0x01 MatterAttributeReport
// continuously, then 0x09 MatterSubscriptionTerminated when the sub ends.
// min_interval_s / max_interval_s: subscription parameters in seconds.
void* matter_subscribe_attribute(void* handle, uint64_t node_id,
                                  uint16_t endpoint_id,
                                  uint32_t cluster_id,
                                  uint32_t attribute_id,
                                  uint16_t min_interval_s,
                                  uint16_t max_interval_s,
                                  Dart_Port reports_port);

void  matter_subscription_shutdown(void* sub_handle);

// ── Event subscriptions ────���─────────────────────────────────────────────────
void* matter_subscribe_event(void* handle, uint64_t node_id,
                              uint16_t endpoint_id,
                              uint32_t cluster_id,
                              uint32_t event_id,
                              uint16_t min_interval_s,
                              uint16_t max_interval_s,
                              Dart_Port events_port);

// ── Groups cluster (cluster 0x0004) — unicast setup ──��──────────────────────
// These are unicast commands sent to individual nodes to configure group
// membership. After setup, multicast commands reach all members simultaneously.
void matter_groups_add_group(void* handle, uint64_t node_id,
                              uint16_t endpoint_id,
                              uint16_t group_id, const char* group_name,
                              Dart_Port result_port);

void matter_groups_remove_group(void* handle, uint64_t node_id,
                                 uint16_t endpoint_id,
                                 uint16_t group_id,
                                 Dart_Port result_port);

void matter_groups_view_group(void* handle, uint64_t node_id,
                               uint16_t endpoint_id,
                               uint16_t group_id,
                               Dart_Port result_port);

void matter_groups_get_membership(void* handle, uint64_t node_id,
                                   uint16_t endpoint_id,
                                   Dart_Port result_port);

// ── GroupKeyManagement cluster (cluster 0x003F) ──────────────────────────────
// Write a group key set to a node. key_set_json: glaze-encoded GroupKeySet.
void matter_group_key_set_write(void* handle, uint64_t node_id,
                                 uint16_t endpoint_id,
                                 const uint8_t* key_set_json, int32_t json_len,
                                 Dart_Port result_port);

// Write the group key map (group_id -> key_set_id binding).
void matter_group_key_map_write(void* handle, uint64_t node_id,
                                 uint16_t endpoint_id,
                                 const uint8_t* map_json, int32_t json_len,
                                 Dart_Port result_port);

// ── Multicast group commands ──────────────────────────────���──────────────────
// Sends a command to all devices in the group via IPv6 multicast.
// group_id in the range [1, 0xFFF7]. The group must be configured on all
// target devices (AddGroup) and a shared key must be installed
// (KeySetWrite + GroupKeyMap) before multicast commands will be accepted.
// result_port: receives 0x20 MatterGroupCommandResult (success) or 0x30 error.
// Note: group commands have no individual-device acknowledgement — multicast
// is fire-and-forget at the transport layer.
void matter_group_invoke_command(void* handle,
                                  uint16_t group_id,
                                  uint16_t endpoint_id,
                                  uint32_t cluster_id,
                                  uint32_t command_id,
                                  const uint8_t* fields_json, int32_t json_len,
                                  Dart_Port result_port);

#ifdef __cplusplus
}
#endif
