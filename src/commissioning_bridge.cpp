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
// Initializes the Matter stack, sets up operational credentials, creates
// a DeviceCommissioner, and bridges commissioning callbacks to Dart via
// Dart_PostCObject_DL.

#include "commissioning_bridge.h"
#include "matter_types.h"

#include <cstring>
#include <map>
#include <optional>
#include <unistd.h>
#include <vector>

#include <app/data-model-provider/Provider.h>
#include <credentials/attestation_verifier/DeviceAttestationVerifier.h>
#include <lib/support/CHIPMem.h>
#include <lib/support/CodeUtils.h>
#include <lib/support/ReadOnlyBuffer.h>
#include <lib/support/logging/CHIPLogging.h>
#include <platform/CHIPDeviceLayer.h>
#include <platform/PlatformManager.h>
#include <setup_payload/ManualSetupPayloadParser.h>
#include <setup_payload/QRCodeSetupPayloadParser.h>

using namespace chip;
using namespace chip::Controller;

// ── Helper: encode and post a discriminator-tagged payload ───────────────────

namespace {

// Persistent storage delegate backed by a simple in-memory or file store.
// For production, replace with a real persistent store.
class SimpleStorageDelegate : public PersistentStorageDelegate
{
public:
    CHIP_ERROR SyncGetKeyValue(const char * key, void * buffer, uint16_t & size) override
    {
        auto it = store_.find(key);
        if (it == store_.end())
            return CHIP_ERROR_PERSISTED_STORAGE_VALUE_NOT_FOUND;
        if (size < it->second.size())
        {
            size = static_cast<uint16_t>(it->second.size());
            return CHIP_ERROR_BUFFER_TOO_SMALL;
        }
        size = static_cast<uint16_t>(it->second.size());
        std::memcpy(buffer, it->second.data(), size);
        return CHIP_NO_ERROR;
    }

    CHIP_ERROR SyncSetKeyValue(const char * key, const void * value, uint16_t size) override
    {
        store_[key] = std::string(static_cast<const char *>(value), size);
        return CHIP_NO_ERROR;
    }

    CHIP_ERROR SyncDeleteKeyValue(const char * key) override
    {
        auto it = store_.find(key);
        if (it == store_.end())
            return CHIP_ERROR_PERSISTED_STORAGE_VALUE_NOT_FOUND;
        store_.erase(it);
        return CHIP_NO_ERROR;
    }

private:
    std::map<std::string, std::string> store_;
};

static SimpleStorageDelegate sStorage;
static bool sStackInitialized = false;

/// Permissive attestation verifier that accepts all devices (development only).
/// Matches the pure virtual signatures from DeviceAttestationVerifier.h exactly.
class PermissiveAttestationVerifier : public Credentials::DeviceAttestationVerifier
{
public:
    void VerifyAttestationInformation(
        const AttestationInfo & info,
        Callback::Callback<void (*)(void *, const AttestationInfo &, Credentials::AttestationVerificationResult)> * cb) override
    {
        cb->mCall(cb->mContext, info, Credentials::AttestationVerificationResult::kSuccess);
    }
    Credentials::AttestationVerificationResult ValidateCertificationDeclarationSignature(const ByteSpan & cmsEnvelope,
                                                                                         ByteSpan & cdContent) override
    {
        cdContent = cmsEnvelope;
        return Credentials::AttestationVerificationResult::kSuccess;
    }
    Credentials::AttestationVerificationResult
    ValidateCertificateDeclarationPayload(const ByteSpan & certDeclBuffer, const ByteSpan & firmwareInfo,
                                          const Credentials::DeviceInfoForAttestation & deviceInfo) override
    {
        return Credentials::AttestationVerificationResult::kSuccess;
    }
    CHIP_ERROR VerifyNodeOperationalCSRInformation(const ByteSpan & nocsrElements, const ByteSpan & attestationChallenge,
                                                   const ByteSpan & attestationSignature,
                                                   const Crypto::P256PublicKey & dacPublicKey, const ByteSpan & csrNonce) override
    {
        return CHIP_NO_ERROR;
    }
    void CheckForRevokedDACChain(
        const AttestationInfo & info,
        Callback::Callback<void (*)(void *, const AttestationInfo &, Credentials::AttestationVerificationResult)> * cb) override
    {
        cb->mCall(cb->mContext, info, Credentials::AttestationVerificationResult::kSuccess);
    }
};

/// Minimal no-op data model provider for controller-only builds.
/// The DeviceControllerFactory requires a non-null dataModelProvider
/// but the commissioner doesn't use it for commissioning operations.
class MinimalDataModelProvider : public app::DataModel::Provider
{
public:
    CHIP_ERROR Shutdown() override { return CHIP_NO_ERROR; }

    // ProviderMetadataTree pure virtuals — return empty/not-found for all
    CHIP_ERROR Endpoints(ReadOnlyBufferBuilder<app::DataModel::EndpointEntry> &) override { return CHIP_NO_ERROR; }
    CHIP_ERROR DeviceTypes(EndpointId, ReadOnlyBufferBuilder<app::DataModel::DeviceTypeEntry> &) override { return CHIP_NO_ERROR; }
    CHIP_ERROR ClientClusters(EndpointId, ReadOnlyBufferBuilder<ClusterId> &) override { return CHIP_NO_ERROR; }
    CHIP_ERROR ServerClusters(EndpointId, ReadOnlyBufferBuilder<app::DataModel::ServerClusterEntry> &) override
    {
        return CHIP_NO_ERROR;
    }
    CHIP_ERROR EventInfo(const app::ConcreteEventPath &, app::DataModel::EventEntry &) override { return CHIP_ERROR_NOT_FOUND; }
    CHIP_ERROR Attributes(const app::ConcreteClusterPath &, ReadOnlyBufferBuilder<app::DataModel::AttributeEntry> &) override
    {
        return CHIP_NO_ERROR;
    }
    CHIP_ERROR GeneratedCommands(const app::ConcreteClusterPath &, ReadOnlyBufferBuilder<CommandId> &) override
    {
        return CHIP_NO_ERROR;
    }
    void Temporary_ReportAttributeChanged(const app::AttributePathParams &) override {}

    // Provider pure virtuals — return unsupported for read/write
    app::DataModel::ActionReturnStatus ReadAttribute(const app::DataModel::ReadAttributeRequest &,
                                                     app::AttributeValueEncoder &) override
    {
        return CHIP_ERROR_UNSUPPORTED_CHIP_FEATURE;
    }
    app::DataModel::ActionReturnStatus WriteAttribute(const app::DataModel::WriteAttributeRequest &,
                                                      app::AttributeValueDecoder &) override
    {
        return CHIP_ERROR_UNSUPPORTED_CHIP_FEATURE;
    }
    CHIP_ERROR AcceptedCommands(const app::ConcreteClusterPath &,
                                ReadOnlyBufferBuilder<app::DataModel::AcceptedCommandEntry> &) override
    {
        return CHIP_NO_ERROR;
    }
    void ListAttributeWriteNotification(const app::ConcreteAttributePath &, app::DataModel::ListWriteOperation,
                                        FabricIndex) override
    {}
    std::optional<app::DataModel::ActionReturnStatus> InvokeCommand(const app::DataModel::InvokeRequest &, TLV::TLVReader &,
                                                                    app::CommandHandler *) override
    {
        return std::nullopt;
    }
};

static MinimalDataModelProvider sDataModelProvider;

void PostTaggedPayload(Dart_Port port, uint8_t discriminator, const uint8_t * data, intptr_t length)
{
    std::vector<uint8_t> buf(1 + length);
    buf[0] = discriminator;
    if (length > 0 && data != nullptr)
    {
        std::memcpy(buf.data() + 1, data, length);
    }

    Dart_CObject obj;
    obj.type                       = Dart_CObject_kTypedData;
    obj.value.as_typed_data.type   = Dart_TypedData_kUint8;
    obj.value.as_typed_data.length = static_cast<intptr_t>(buf.size());
    obj.value.as_typed_data.values = buf.data();

    Dart_PostCObject_DL(port, &obj);
}

} // namespace

// ── CommissioningBridge ──────────────────────────────────────────────────────

CommissioningBridge::CommissioningBridge(Dart_Port events_port, const std::string & storage_path) :
    events_port_(events_port), storage_path_(storage_path), cred_issuer_(0),
    attribute_bridge_(this), group_bridge_(this)
{

    CHIP_ERROR err = InitStack();
    if (err != CHIP_NO_ERROR)
    {
        ChipLogError(Controller, "Failed to init CHIP stack: %" CHIP_ERROR_FORMAT, err.Format());
        return;
    }

    // InitCommissioner touches the CHIP stack — must hold the stack lock
    DeviceLayer::PlatformMgr().LockChipStack();
    err = InitCommissioner();
    DeviceLayer::PlatformMgr().UnlockChipStack();

    if (err != CHIP_NO_ERROR)
    {
        ChipLogError(Controller, "Failed to init commissioner: %" CHIP_ERROR_FORMAT, err.Format());
        return;
    }

    initialized_ = true;
    ChipLogProgress(Controller, "matter_dart: Commissioner initialized, storage=%s", storage_path.c_str());
}

CommissioningBridge::~CommissioningBridge()
{
    if (sStackInitialized)
    {
        // Stop the event loop first — after this returns, no more
        // callbacks will fire and we can safely touch SDK objects
        // without holding the stack lock (same pattern as chip-tool).
        (void) DeviceLayer::PlatformMgr().StopEventLoopTask();
        sStackInitialized = false;
    }
    if (initialized_)
    {
        // Shutdown commissioner and factory after event loop is stopped.
        // No lock needed since the event loop thread is gone.
        commissioner_.Shutdown();
        DeviceControllerFactory::GetInstance().Shutdown();
        initialized_ = false;
    }
}

CHIP_ERROR CommissioningBridge::InitStack()
{
    if (sStackInitialized)
        return CHIP_NO_ERROR;

    // Initialize the CHIP memory allocator
    ReturnErrorOnFailure(chip::Platform::MemoryInit());

    // Initialize the platform layer
    ReturnErrorOnFailure(DeviceLayer::PlatformMgr().InitChipStack());

    // Start the Matter event loop on a background thread
    ReturnErrorOnFailure(DeviceLayer::PlatformMgr().StartEventLoopTask());

    sStackInitialized = true;
    return CHIP_NO_ERROR;
}

CHIP_ERROR CommissioningBridge::InitCommissioner()
{
    // Initialize persistent storage components
    ReturnErrorOnFailure(operational_keystore_.Init(&sStorage));
    ReturnErrorOnFailure(op_cert_store_.Init(&sStorage));

    // Initialize the group data provider
    group_data_provider_.SetStorageDelegate(&sStorage);
    group_data_provider_.SetSessionKeystore(&session_keystore_);
    ReturnErrorOnFailure(group_data_provider_.Init());
    Credentials::SetGroupDataProvider(&group_data_provider_);

    // Initialize the credential issuer (generates NOC chains)
    ReturnErrorOnFailure(cred_issuer_.Initialize(sStorage));

    // Device attestation: use a permissive verifier for development.
    // The default DAC verifier is not built in controller-only mode.
    // For production, replace with a real attestation verifier.
    static PermissiveAttestationVerifier sPermissiveVerifier;
    Credentials::SetDeviceAttestationVerifier(&sPermissiveVerifier);

    // Configure the factory
    FactoryInitParams factoryParams;
    factoryParams.fabricIndependentStorage = &sStorage;
    factoryParams.operationalKeystore      = &operational_keystore_;
    factoryParams.opCertStore              = &op_cert_store_;
    factoryParams.groupDataProvider        = &group_data_provider_;
    factoryParams.sessionKeystore          = &session_keystore_;
    factoryParams.enableServerInteractions = false;
    // The factory requires a dataModelProvider. For a controller-only build,
    // pass nullptr and let the SDK use its internal fallback, or provide
    // the codegen instance if available.
    factoryParams.dataModelProvider = &sDataModelProvider;

    ReturnErrorOnFailure(DeviceControllerFactory::GetInstance().Init(factoryParams));

    // Set up the commissioner
    SetupParams commissionerParams;
    commissionerParams.pairingDelegate                = this;
    commissionerParams.operationalCredentialsDelegate = &cred_issuer_;
    commissionerParams.controllerVendorId             = VendorId::TestVendor1;
    commissionerParams.permitMultiControllerFabrics   = false;
    commissionerParams.deviceAttestationVerifier      = &sPermissiveVerifier;

    ReturnErrorOnFailure(DeviceControllerFactory::GetInstance().SetupCommissioner(commissionerParams, commissioner_));

    return CHIP_NO_ERROR;
}

// ── Commissioning ────────────────────────────────────────────────────────────

// Context for ScheduleWork callback
struct CommissionWorkData
{
    CommissioningBridge * bridge;
    NodeId node_id;
    std::string setup_payload;
    Dart_Port result_port;
};

static void DoCommissionOnChipThread(intptr_t context)
{
    auto * data   = reinterpret_cast<CommissionWorkData *>(context);
    auto * bridge = data->bridge;

    bridge->commission_result_port_ = data->result_port;
    bridge->commissioning_node_id_  = data->node_id;
    bridge->GetCommissioner().RegisterPairingDelegate(bridge);

    CHIP_ERROR err = bridge->GetCommissioner().PairDevice(data->node_id, data->setup_payload.c_str());

    if (err != CHIP_NO_ERROR)
    {
        ChipLogError(Controller, "PairDevice failed: %" CHIP_ERROR_FORMAT, err.Format());
        CommissioningBridge::PostError(
            data->result_port,
            MatterError{ static_cast<uint32_t>(err.AsInteger()), std::string("PairDevice failed: ") + err.Format() });
        bridge->commission_result_port_ = 0;
    }

    delete data;
}

void CommissioningBridge::Commission(uint64_t node_id, const std::string & setup_payload, Dart_Port result_port)
{
    if (!initialized_)
    {
        PostError(result_port, MatterError{ 0x01, "Commissioner not initialized" });
        return;
    }

    auto * work = new CommissionWorkData{ this, static_cast<NodeId>(node_id), setup_payload, result_port };
    (void) DeviceLayer::PlatformMgr().ScheduleWork(DoCommissionOnChipThread, reinterpret_cast<intptr_t>(work));
}

void CommissioningBridge::Unpair(uint64_t node_id, Dart_Port result_port)
{
    if (!initialized_)
    {
        PostError(result_port, MatterError{ 0x01, "Commissioner not initialized" });
        return;
    }

    unpair_result_port_ = result_port;

    CHIP_ERROR err = commissioner_.UnpairDevice(static_cast<NodeId>(node_id));
    if (err != CHIP_NO_ERROR)
    {
        PostError(result_port,
                  MatterError{ static_cast<uint32_t>(err.AsInteger()), std::string("UnpairDevice failed: ") + err.Format() });
        unpair_result_port_ = 0;
    }
}

// ── DevicePairingDelegate callbacks ──────────────────────────────────────────
// These are called on the Matter event loop thread.

void CommissioningBridge::OnStatusUpdate(chip::Controller::DevicePairingDelegate::Status status)
{
    ChipLogProgress(Controller, "matter_dart: OnStatusUpdate %d", static_cast<int>(status));

    if (commission_result_port_ != 0)
    {
        const char * name = (status == Status::SecurePairingSuccess) ? "SecurePairingSuccess" : "SecurePairingFailed";
        MatterCommissionStage stage{ 0, 2, name };
        PostCommissionStage(commission_result_port_, stage);
    }
}

void CommissioningBridge::OnPairingComplete(CHIP_ERROR error)
{
    ChipLogProgress(Controller, "matter_dart: OnPairingComplete %s", chip::ErrorStr(error));

    if (commission_result_port_ != 0)
    {
        if (error != CHIP_NO_ERROR)
        {
            PostError(
                commission_result_port_,
                MatterError{ static_cast<uint32_t>(error.AsInteger()), std::string("Pairing failed: ") + chip::ErrorStr(error) });
            commission_result_port_ = 0;
        }
        else
        {
            MatterCommissionStage stage{ 1, 2, "PairingComplete" };
            PostCommissionStage(commission_result_port_, stage);
        }
    }
}

void CommissioningBridge::OnCommissioningComplete(chip::NodeId deviceId, CHIP_ERROR error)
{
    ChipLogProgress(Controller, "matter_dart: OnCommissioningComplete node=0x" ChipLogFormatX64 " %s", ChipLogValueX64(deviceId),
                    chip::ErrorStr(error));

    if (commission_result_port_ != 0)
    {
        if (error != CHIP_NO_ERROR)
        {
            PostError(commission_result_port_,
                      MatterError{ static_cast<uint32_t>(error.AsInteger()),
                                   std::string("Commissioning failed: ") + chip::ErrorStr(error) });
        }
        else
        {
            MatterNodeInfo info{ deviceId, 0, 0, "" };
            PostNodeAdded(commission_result_port_, info);
            PostNodeAdded(events_port_, info);
        }
        commission_result_port_ = 0;
    }
}

void CommissioningBridge::OnCommissioningStatusUpdate(chip::PeerId peerId, chip::Controller::CommissioningStage stageCompleted,
                                                      CHIP_ERROR error)
{
    const char * stageName = StageToString(stageCompleted);
    ChipLogProgress(Controller, "matter_dart: CommissioningStage %s %s", stageName, chip::ErrorStr(error));

    if (commission_result_port_ != 0 && error == CHIP_NO_ERROR)
    {
        MatterCommissionStage stage{ static_cast<uint32_t>(stageCompleted), static_cast<uint32_t>(CommissioningStage::kCleanup),
                                     stageName };
        PostCommissionStage(commission_result_port_, stage);
    }
}

void CommissioningBridge::OnPairingDeleted(CHIP_ERROR error)
{
    ChipLogProgress(Controller, "matter_dart: OnPairingDeleted %s", chip::ErrorStr(error));

    if (unpair_result_port_ != 0)
    {
        if (error != CHIP_NO_ERROR)
        {
            PostError(
                unpair_result_port_,
                MatterError{ static_cast<uint32_t>(error.AsInteger()), std::string("Unpair failed: ") + chip::ErrorStr(error) });
        }
        else
        {
            MatterNodeInfo info{ commissioning_node_id_, 0, 0, "" };
            PostNodeRemoved(unpair_result_port_, info);
            PostNodeRemoved(events_port_, info);
        }
        unpair_result_port_ = 0;
    }
}

// ── Static post helpers ──────────────────────────────────────────────────────

void CommissioningBridge::PostError(Dart_Port port, const MatterError & error)
{
    std::vector<uint8_t> payload;
    payload.resize(4 + error.message.size());
    std::memcpy(payload.data(), &error.code, 4);
    std::memcpy(payload.data() + 4, error.message.data(), error.message.size());

    PostTaggedPayload(port, kDiscriminatorError, payload.data(), payload.size());
}

void CommissioningBridge::PostNodeAdded(Dart_Port port, const MatterNodeInfo & info)
{
    std::vector<uint8_t> payload(8);
    std::memcpy(payload.data(), &info.node_id, 8);

    PostTaggedPayload(port, kDiscriminatorNodeAdded, payload.data(), payload.size());
}

void CommissioningBridge::PostNodeRemoved(Dart_Port port, const MatterNodeInfo & info)
{
    std::vector<uint8_t> payload(8);
    std::memcpy(payload.data(), &info.node_id, 8);

    PostTaggedPayload(port, kDiscriminatorNodeRemoved, payload.data(), payload.size());
}

void CommissioningBridge::PostCommissionStage(Dart_Port port, const MatterCommissionStage & stage)
{
    std::vector<uint8_t> payload;
    payload.resize(8 + stage.stage_name.size());
    std::memcpy(payload.data(), &stage.stage_index, 4);
    std::memcpy(payload.data() + 4, &stage.stage_count, 4);
    std::memcpy(payload.data() + 8, stage.stage_name.data(), stage.stage_name.size());

    PostTaggedPayload(port, kDiscriminatorCommissionStage, payload.data(), payload.size());
}
