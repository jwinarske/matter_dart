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

// commissioning_bridge.cpp — DeviceCommissioner wrapper implementation.
//
// This file implements the CommissioningBridge class that wraps the Matter
// SDK's DeviceCommissioner. All SDK callbacks are forwarded to Dart via
// Dart_PostCObject_DL.

#include "commissioning_bridge.h"
#include "matter_bridge.h"
#include "matter_types.h"

#include <cstring>
#include <vector>

// ── Helper: encode and post a discriminator-tagged payload ───────────────────

namespace {

void PostTaggedPayload(Dart_Port port, uint8_t discriminator,
                       const uint8_t* data, intptr_t length) {
    // Allocate buffer: 1 byte discriminator + payload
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

void PostSentinel(Dart_Port port) {
    uint8_t sentinel = kDiscriminatorSentinel;
    Dart_CObject obj;
    obj.type = Dart_CObject_kTypedData;
    obj.value.as_typed_data.type = Dart_TypedData_kUint8;
    obj.value.as_typed_data.length = 1;
    obj.value.as_typed_data.values = &sentinel;
    Dart_PostCObject_DL(port, &obj);
}

}  // namespace

// ── CommissioningBridge ──────────────────────────────────────────────────────

CommissioningBridge::CommissioningBridge(Dart_Port events_port,
                                         const std::string& storage_path)
    : events_port_(events_port),
      storage_path_(storage_path) {
    // TODO: Initialize chip::Controller::DeviceCommissioner
    // This requires:
    //   1. chip::DeviceLayer::PlatformMgr().InitChipStack()
    //   2. Setting up the operational credentials provider
    //   3. Initializing the commissioner with a fabric index
    //   4. Starting the Matter event loop thread
    //
    // The actual SDK initialization will be connected when integrating
    // with a built connectedhomeip SDK.
}

CommissioningBridge::~CommissioningBridge() {
    // TODO: Shutdown commissioner and Matter stack
    // commissioner_->Shutdown();
    // chip::DeviceLayer::PlatformMgr().Shutdown();
}

void CommissioningBridge::Commission(uint64_t node_id,
                                      const std::string& setup_payload,
                                      Dart_Port result_port) {
    // TODO: Implement actual commissioning via DeviceCommissioner
    //
    // The real implementation will:
    //   1. Parse the setup_payload (QR code MT:... or manual code)
    //   2. Call commissioner_->PairDevice(node_id, params)
    //   3. Register callbacks that post MatterCommissionStage events
    //   4. On completion, post MatterNodeAdded or MatterError
    //
    // All callbacks run on the Matter event loop thread and use
    // Dart_PostCObject_DL to deliver to Dart asynchronously.

    // Placeholder: post a commissioning stage and node-added
    MatterCommissionStage stage{0, 1, "Complete"};
    PostCommissionStage(result_port, stage);

    MatterNodeInfo info{node_id, 0, 0, ""};
    PostNodeAdded(result_port, info);
}

void CommissioningBridge::Unpair(uint64_t node_id, Dart_Port result_port) {
    // TODO: Implement actual unpairing via DeviceCommissioner
    MatterNodeInfo info{node_id, 0, 0, ""};
    PostNodeRemoved(result_port, info);
    PostNodeRemoved(events_port_, info);
}

// ── Static post helpers ──────────────────────────────────────────────────────

void CommissioningBridge::PostError(Dart_Port port,
                                     const MatterError& error) {
    // TODO: Encode via glaze
    // For now, send a minimal error payload
    std::vector<uint8_t> payload;
    // Serialize error.code (4 bytes LE) + error.message
    payload.resize(4 + error.message.size());
    std::memcpy(payload.data(), &error.code, 4);
    std::memcpy(payload.data() + 4, error.message.data(), error.message.size());

    PostTaggedPayload(port, kDiscriminatorError,
                      payload.data(), payload.size());
}

void CommissioningBridge::PostNodeAdded(Dart_Port port,
                                         const MatterNodeInfo& info) {
    // TODO: Encode via glaze
    std::vector<uint8_t> payload(8);
    std::memcpy(payload.data(), &info.node_id, 8);

    PostTaggedPayload(port, kDiscriminatorNodeAdded,
                      payload.data(), payload.size());
}

void CommissioningBridge::PostNodeRemoved(Dart_Port port,
                                           const MatterNodeInfo& info) {
    std::vector<uint8_t> payload(8);
    std::memcpy(payload.data(), &info.node_id, 8);

    PostTaggedPayload(port, kDiscriminatorNodeRemoved,
                      payload.data(), payload.size());
}

void CommissioningBridge::PostCommissionStage(Dart_Port port,
                                               const MatterCommissionStage& stage) {
    // TODO: Encode via glaze
    std::vector<uint8_t> payload;
    payload.resize(8 + stage.stage_name.size());
    std::memcpy(payload.data(), &stage.stage_index, 4);
    std::memcpy(payload.data() + 4, &stage.stage_count, 4);
    std::memcpy(payload.data() + 8, stage.stage_name.data(),
                stage.stage_name.size());

    PostTaggedPayload(port, kDiscriminatorCommissionStage,
                      payload.data(), payload.size());
}

void CommissioningBridge::PostAttributeReport(
    Dart_Port port, const MatterAttributeReport& report) {
    // TODO: Encode via glaze — full attribute report with TLV payload
    PostTaggedPayload(port, kDiscriminatorAttributeReport, nullptr, 0);
}
