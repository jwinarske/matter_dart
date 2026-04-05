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

// attribute_bridge.h — ReadClient / WriteClient / CommandSender bridge.
//
// Handles one-shot attribute reads, attribute writes, command invocations,
// and persistent attribute / event subscriptions.
//
// All public methods enqueue work on the Matter event-loop thread via
// PlatformMgr().ScheduleWork().  Results are delivered to Dart via
// Dart_PostCObject_DL with discriminator-tagged binary payloads.
//
// Threading model:
//   • Public methods are called from the Dart isolate thread.
//   • All SDK objects are created and destroyed on the CHIP thread.
//   • g_live_subscriptions is only ever accessed from the CHIP thread.

#pragma once

#include "matter_types.h"
#include <dart_api_dl.h>

#include <cstdint>

// Forward declaration — full definition in commissioning_bridge.h
class CommissioningBridge;

/// Bridge for all post-commissioning interaction-model operations.
class AttributeBridge
{
public:
    explicit AttributeBridge(CommissioningBridge * commissioner);
    ~AttributeBridge() = default;

    // ── One-shot attribute read ───────────────────────────────────────────────
    // result_port receives 0x01 MatterAttributeReport for each attribute,
    // then 0xFF sentinel.
    // endpoint_id / cluster_id / attribute_id == 0xFFFF…FFFF → wildcard.
    void ReadAttribute(uint64_t node_id, uint16_t endpoint_id,
                       uint32_t cluster_id, uint32_t attribute_id,
                       Dart_Port result_port);

    // ── Attribute write ───────────────────────────────────────────────────────
    // tlv_buf: TLV-encoded attribute value (anonymous tag).
    // result_port receives 0x04 WriteResponse (status=0) or 0x30 MatterError.
    void WriteAttribute(uint64_t node_id, uint16_t endpoint_id,
                        uint32_t cluster_id, uint32_t attribute_id,
                        const uint8_t * tlv_buf, int32_t tlv_len,
                        Dart_Port result_port);

    // ── Command invocation ────────────────────────────────────────────────────
    // fields_tlv: TLV-encoded command fields struct, or empty for no-arg commands.
    // result_port receives 0x03 CommandResponse (4-byte status) or 0x30 MatterError.
    void InvokeCommand(uint64_t node_id, uint16_t endpoint_id,
                       uint32_t cluster_id, uint32_t command_id,
                       const uint8_t * fields_tlv, int32_t tlv_len,
                       Dart_Port result_port);

    // ── Attribute subscription ────────────────────────────────────────────────
    // Returns an opaque subscription handle (ReadContext*) cast to void*.
    // The handle must be freed via ShutdownSubscription().
    // reports_port receives 0x08 SubscriptionEstablished, then 0x01 reports,
    // then 0x09 SubscriptionTerminated when the subscription ends.
    void * SubscribeAttribute(uint64_t node_id, uint16_t endpoint_id,
                              uint32_t cluster_id, uint32_t attribute_id,
                              uint16_t min_interval_s, uint16_t max_interval_s,
                              Dart_Port reports_port);

    // ── Event subscription ────────────────────────────────────────────────────
    // events_port receives 0x08, then 0x02 EventReport, then 0x09.
    void * SubscribeEvent(uint64_t node_id, uint16_t endpoint_id,
                          uint32_t cluster_id, uint32_t event_id,
                          uint16_t min_interval_s, uint16_t max_interval_s,
                          Dart_Port events_port);

    // ── Subscription shutdown ─────────────────────────────────────────────────
    // Thread-safe: schedules cleanup on the CHIP event-loop thread.
    static void ShutdownSubscription(void * sub_handle);

private:
    CommissioningBridge * commissioner_;
};

