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

// commissioning_bridge.h — DeviceCommissioner wrapper for the Matter bridge.
//
// Wraps chip::Controller::DeviceCommissioner to provide commissioning
// and node management. Callbacks are delivered to Dart via
// Dart_PostCObject_DL with discriminator-tagged payloads.

#pragma once

#include "dart_api_dl.h"
#include "matter_types.h"

#include <cstdint>
#include <functional>
#include <memory>
#include <string>

// Forward declarations for Matter SDK types
namespace chip {
namespace Controller {
class DeviceCommissioner;
}
}

class CommissioningBridge {
public:
    CommissioningBridge(Dart_Port events_port, const std::string& storage_path);
    ~CommissioningBridge();

    // Commission a device into the fabric.
    // Sends MatterCommissionStage (0x05) progress, then MatterNodeAdded (0x06)
    // or MatterError (0x30) to result_port.
    void Commission(uint64_t node_id, const std::string& setup_payload,
                    Dart_Port result_port);

    // Remove a device from the fabric.
    // Sends MatterNodeRemoved (0x07) or MatterError (0x30) to result_port.
    void Unpair(uint64_t node_id, Dart_Port result_port);

    // Get the underlying DeviceCommissioner handle for use by other bridges.
    chip::Controller::DeviceCommissioner* GetCommissioner() const {
        return commissioner_.get();
    }

private:
    Dart_Port events_port_;
    std::string storage_path_;
    std::unique_ptr<chip::Controller::DeviceCommissioner> commissioner_;

    // Post a discriminator-tagged message to a Dart port.
    static void PostAttributeReport(Dart_Port port,
                                     const MatterAttributeReport& report);
    static void PostError(Dart_Port port, const MatterError& error);
    static void PostNodeAdded(Dart_Port port, const MatterNodeInfo& info);
    static void PostNodeRemoved(Dart_Port port, const MatterNodeInfo& info);
    static void PostCommissionStage(Dart_Port port,
                                     const MatterCommissionStage& stage);
};
