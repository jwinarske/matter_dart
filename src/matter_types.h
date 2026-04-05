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

// matter_types.h — Glaze-serialisable structs for the Matter bridge wire protocol.
//
// These structs are encoded by the C++ bridge (via glaze) and decoded
// by the Dart FFI layer. Each struct corresponds to a discriminator byte
// in the wire protocol (see matter_bridge.h).
//
// All structs are header-only and use standard C++ types for glaze
// compatibility. Fields match Matter SDK naming conventions.

#pragma once

#include <cstdint>
#include <string>
#include <vector>

// ── Wire discriminator constants ────���────────────────────────────────────────

constexpr uint8_t kDiscriminatorAttributeReport          = 0x01;
constexpr uint8_t kDiscriminatorEventReport              = 0x02;
constexpr uint8_t kDiscriminatorCommandResponse          = 0x03;
constexpr uint8_t kDiscriminatorWriteResponse            = 0x04;
constexpr uint8_t kDiscriminatorCommissionStage          = 0x05;
constexpr uint8_t kDiscriminatorNodeAdded                = 0x06;
constexpr uint8_t kDiscriminatorNodeRemoved              = 0x07;
constexpr uint8_t kDiscriminatorSubscriptionEstablished  = 0x08;
constexpr uint8_t kDiscriminatorSubscriptionTerminated   = 0x09;
constexpr uint8_t kDiscriminatorGroupCommandResult       = 0x20;
constexpr uint8_t kDiscriminatorError                    = 0x30;
constexpr uint8_t kDiscriminatorSentinel                 = 0xFF;

// ── Attribute report ──────────���──────────────────────────���───────────────────

struct MatterAttributeReport {
    uint64_t node_id;
    uint16_t endpoint_id;
    uint32_t cluster_id;
    uint32_t attribute_id;
    uint32_t data_version;
    // TLV payload follows as raw bytes after the glaze envelope
    std::vector<uint8_t> tlv_value;
};

// ── Event report ─────────────────────────────────────────────────────────────

struct MatterEventReport {
    uint64_t node_id;
    uint16_t endpoint_id;
    uint32_t cluster_id;
    uint32_t event_id;
    uint64_t event_number;
    uint8_t  priority;       // 0=debug, 1=info, 2=critical
    uint64_t timestamp_ms;
    std::vector<uint8_t> tlv_value;
};

// ���─ Command response ───────────────────────────────────────────────────���─────

struct MatterCommandResponse {
    uint64_t node_id;
    uint16_t endpoint_id;
    uint32_t cluster_id;
    uint32_t command_id;
    uint32_t status_code;    // 0 = success
    std::string status_message;
    std::vector<uint8_t> tlv_response;
};

// ── Write response ─────────────��─────────────────────────────────────────────

struct MatterWriteResponse {
    uint64_t node_id;
    uint16_t endpoint_id;
    uint32_t cluster_id;
    uint32_t attribute_id;
    uint32_t status_code;
    std::string status_message;
};

// ── Commissioning stage ───────────���────────────────────────��─────────────────

struct MatterCommissionStage {
    uint32_t stage_index;
    uint32_t stage_count;
    std::string stage_name;
};

// ── Node added / removed ─────────────────────────────────────────────────────

struct MatterNodeInfo {
    uint64_t node_id;
    uint16_t vendor_id;
    uint16_t product_id;
    std::string device_name;
};

// ── Subscription lifecycle ────────────────────────────────────────────��──────

struct MatterSubscriptionEstablished {
    uint64_t subscription_id;
    uint64_t node_id;
};

struct MatterSubscriptionTerminated {
    uint64_t subscription_id;
    uint64_t node_id;
    uint32_t reason;         // CHIP_ERROR code
    std::string reason_message;
};

// ── Group command result ────────────────────────────��────────────────────────

struct MatterGroupCommandResult {
    uint16_t group_id;
    uint32_t cluster_id;
    uint32_t command_id;
    bool     dispatched;     // true if multicast packet was sent
};

// ── Error ──────��──────────────────────────────────────────��──────────────────

struct MatterError {
    uint32_t code;
    std::string message;
};

// ── Group key types ──────────────���─────────────────────��─────────────────────

enum class GroupKeySecurityPolicy : uint8_t {
    kTrustFirst    = 0,
    kCacheAndSync  = 1,
};

struct GroupKeySet {
    uint16_t group_key_set_id;
    GroupKeySecurityPolicy security_policy;
    std::vector<uint8_t> epoch_key0;
    uint64_t epoch_start_time0;
    std::vector<uint8_t> epoch_key1;
    uint64_t epoch_start_time1;
    std::vector<uint8_t> epoch_key2;
    uint64_t epoch_start_time2;
};

struct GroupKeyMapEntry {
    uint16_t group_id;
    uint16_t group_key_set_id;
};

// ── Access control types ────────���─────────────────────���──────────────────────

enum class AccessControlPrivilege : uint8_t {
    kView      = 1,
    kProxyView = 2,
    kOperate   = 3,
    kManage    = 4,
    kAdminister = 5,
};

enum class AccessControlAuthMode : uint8_t {
    kPase  = 1,
    kCase  = 2,
    kGroup = 3,
};

struct AccessControlEntry {
    AccessControlPrivilege privilege;
    AccessControlAuthMode  auth_mode;
    std::vector<uint64_t>  subjects;
    // targets omitted for simplicity — null means "all endpoints/clusters"
};
