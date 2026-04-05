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

#include "attribute_bridge.h"
#include "group_bridge.h"
#include "matter_types.h"
#include <dart_api_dl.h>

#include <cstdint>
#include <memory>
#include <string>

#ifndef MATTER_IDE_ONLY

#include <controller/CHIPDeviceController.h>
#include <controller/CHIPDeviceControllerFactory.h>
#include <controller/ExampleOperationalCredentialsIssuer.h>
#include <credentials/DeviceAttestationCredsProvider.h>
#include <credentials/GroupDataProviderImpl.h>
#include <credentials/PersistentStorageOpCertStore.h>
#include <credentials/attestation_verifier/DeviceAttestationVerifier.h>
#include <crypto/PersistentStorageOperationalKeystore.h>
#include <crypto/RawKeySessionKeystore.h>
#include <platform/CHIPDeviceLayer.h>
#include <platform/PlatformManager.h>

/// Bridge between the Matter SDK's DeviceCommissioner and Dart.
///
/// Implements DevicePairingDelegate to receive commissioning callbacks
/// and forwards them to Dart ReceivePorts via Dart_PostCObject_DL.
class CommissioningBridge : public chip::Controller::DevicePairingDelegate
{
public:
    CommissioningBridge(Dart_Port events_port, const std::string & storage_path);
    ~CommissioningBridge() override;

    /// Commission a device into the fabric.
    /// Posts MatterCommissionStage (0x05) progress, then MatterNodeAdded (0x06)
    /// or MatterError (0x30) to result_port.
    void Commission(uint64_t node_id, const std::string & setup_payload, Dart_Port result_port);

    /// Remove a device from the fabric.
    void Unpair(uint64_t node_id, Dart_Port result_port);

    /// Get the commissioner for use by other bridges (attribute reads, etc.)
    chip::Controller::DeviceCommissioner & GetCommissioner() { return commissioner_; }

    bool IsInitialized() const { return initialized_; }

    // ── Sub-bridge accessors ─────────────────────────────────────────────────
    AttributeBridge & GetAttributeBridge() { return attribute_bridge_; }
    GroupBridge & GetGroupBridge() { return group_bridge_; }

    // ── DevicePairingDelegate overrides ─────────────────────────────────────

    void OnStatusUpdate(chip::Controller::DevicePairingDelegate::Status status) override;
    void OnPairingComplete(CHIP_ERROR error) override;
    void OnCommissioningComplete(chip::NodeId deviceId, CHIP_ERROR error) override;
    void OnCommissioningStatusUpdate(chip::PeerId peerId, chip::Controller::CommissioningStage stageCompleted,
                                     CHIP_ERROR error) override;
    void OnPairingDeleted(CHIP_ERROR error) override;

    // Public for access by ScheduleWork callbacks
    Dart_Port events_port_;
    Dart_Port commission_result_port_ = 0;
    Dart_Port unpair_result_port_     = 0;
    uint64_t commissioning_node_id_   = 0;

private:
    std::string storage_path_;
    bool initialized_ = false;

    // Matter SDK objects
    chip::Controller::DeviceCommissioner commissioner_;
    chip::Controller::ExampleOperationalCredentialsIssuer cred_issuer_;
    chip::PersistentStorageOperationalKeystore operational_keystore_;
    chip::Credentials::PersistentStorageOpCertStore op_cert_store_;
    chip::Credentials::GroupDataProviderImpl group_data_provider_;
    chip::Crypto::RawKeySessionKeystore session_keystore_;

    // Sub-bridges — order matters: attribute_bridge_ and group_bridge_ must be
    // initialised after commissioner_ (which is default-constructed first).
    AttributeBridge attribute_bridge_;
    GroupBridge group_bridge_;

    // Stack initialization
    CHIP_ERROR InitStack();
    CHIP_ERROR InitCommissioner();

public:
    // Post helpers (public for ScheduleWork callbacks)
    static void PostError(Dart_Port port, const MatterError & error);
    static void PostNodeAdded(Dart_Port port, const MatterNodeInfo & info);
    static void PostNodeRemoved(Dart_Port port, const MatterNodeInfo & info);
    static void PostCommissionStage(Dart_Port port, const MatterCommissionStage & stage);
};

#else // MATTER_IDE_ONLY

/// Stub class for IDE-only / Windows builds where the Matter SDK is absent.
/// Provides the same public interface as the real CommissioningBridge so that
/// all other translation units compile for code-completion and syntax analysis.
class CommissioningBridge
{
public:
    CommissioningBridge(Dart_Port events_port, const std::string & storage_path);
    ~CommissioningBridge();

    void Commission(uint64_t node_id, const std::string & setup_payload, Dart_Port result_port);
    void Unpair(uint64_t node_id, Dart_Port result_port);

    bool IsInitialized() const { return false; }

    AttributeBridge & GetAttributeBridge() { return attribute_bridge_; }
    GroupBridge & GetGroupBridge() { return group_bridge_; }

    // Public for access by ScheduleWork callbacks
    Dart_Port events_port_;
    Dart_Port commission_result_port_ = 0;
    Dart_Port unpair_result_port_     = 0;
    uint64_t commissioning_node_id_   = 0;

private:
    std::string storage_path_;
    bool initialized_ = false;

    AttributeBridge attribute_bridge_;
    GroupBridge group_bridge_;

public:
    static void PostError(Dart_Port port, const MatterError & error);
    static void PostNodeAdded(Dart_Port port, const MatterNodeInfo & info);
    static void PostNodeRemoved(Dart_Port port, const MatterNodeInfo & info);
    static void PostCommissionStage(Dart_Port port, const MatterCommissionStage & stage);
};

#endif // MATTER_IDE_ONLY

