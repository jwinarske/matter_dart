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

// attribute_bridge.cpp — ReadClient / WriteClient / CommandSender implementation.

#include "attribute_bridge.h"
#include "commissioning_bridge.h"
#include "matter_types.h"
#include "tlv_decoder.h"

#include <cstring>
#include <memory>
#include <unordered_set>
#include <vector>

#include <app/CommandPathParams.h>
#include <app/CommandSender.h>
#include <app/InteractionModelEngine.h>
#include <app/ReadClient.h>
#include <app/ReadPrepareParams.h>
#include <app/WriteClient.h>
#include <lib/core/TLVWriter.h>
#include <platform/CHIPDeviceLayer.h>
#include <platform/PlatformManager.h>

using namespace chip;
using namespace chip::app;

// ── Internal wire helpers ─────────────────────────────────────────────────────

namespace {

void PostTaggedPayload(Dart_Port port, uint8_t disc, const uint8_t * data, intptr_t len)
{
    std::vector<uint8_t> buf(static_cast<size_t>(1 + len));
    buf[0] = disc;
    if (len > 0 && data != nullptr)
        std::memcpy(buf.data() + 1, data, static_cast<size_t>(len));

    Dart_CObject obj;
    obj.type                       = Dart_CObject_kTypedData;
    obj.value.as_typed_data.type   = Dart_TypedData_kUint8;
    obj.value.as_typed_data.length = static_cast<intptr_t>(buf.size());
    obj.value.as_typed_data.values = buf.data();

    Dart_PostCObject_DL(port, &obj);
}

void PostSentinel(Dart_Port port)
{
    PostTaggedPayload(port, kDiscriminatorSentinel, nullptr, 0);
}

void PostBridgeError(Dart_Port port, CHIP_ERROR err)
{
    const char * msg    = err.Format();
    size_t msg_len      = std::strlen(msg);
    uint32_t code       = static_cast<uint32_t>(err.AsInteger());

    std::vector<uint8_t> payload(4 + msg_len);
    std::memcpy(payload.data(), &code, 4);
    std::memcpy(payload.data() + 4, msg, msg_len);

    PostTaggedPayload(port, kDiscriminatorError, payload.data(),
                      static_cast<intptr_t>(payload.size()));
}

// ── Subscription registry (CHIP thread only) ──────────────────────────────────
// All insertions / erasures happen inside ScheduleWork callbacks.
static std::unordered_set<void *> g_live_subscriptions;

} // namespace

// ═════════════════════════════════════════════════════════════════════════════
// ReadClient callback — one-shot reads and attribute/event subscriptions
// ═════════════════════════════════════════════════════════════════════════════

// Forward-declare context so the callback wrapper can hold a pointer to it.
struct ReadContext;

class ReadCallbackWrapper : public ReadClient::Callback
{
public:
    ReadCallbackWrapper(ReadContext * ctx, bool is_subscription)
        : ctx_(ctx), is_subscription_(is_subscription)
    {}

    // Owned here for subscriptions; for reads the ReadClient owns itself
    // (via unique_ptr below which is reset in OnDone).
    std::unique_ptr<ReadClient> read_client;

    void OnAttributeData(const ConcreteDataAttributePath & path, TLV::TLVReader * data,
                         const StatusIB & status) override;

    void OnEventData(const EventHeader & header, TLV::TLVReader * data,
                     const StatusIB * status) override;

    void OnError(CHIP_ERROR error) override;

    void OnDone(ReadClient * client) override;

    void OnSubscriptionEstablished(SubscriptionId /* id */) override;

private:
    ReadContext * ctx_;
    bool is_subscription_;
};

struct ReadContext
{
    CommissioningBridge * bridge        = nullptr;
    NodeId node_id                      = 0;
    EndpointId endpoint_id              = 0;
    ClusterId cluster_id                = 0;
    AttributeId attribute_id            = 0;
    EventId event_id                    = 0;
    bool is_event_sub                   = false;
    Dart_Port result_port               = 0;
    bool is_subscription                = false;
    uint16_t min_interval_s             = 0;
    uint16_t max_interval_s             = 30;

    // Connection callbacks — must stay alive until GetConnectedDevice fires.
    Callback::Callback<OnDeviceConnected> connected_cb;
    Callback::Callback<OnDeviceConnectionFailure> fail_cb;

    // Callback wrapper (owns the ReadClient once created).
    std::unique_ptr<ReadCallbackWrapper> read_callback;

    ReadContext()
        : connected_cb(OnDeviceConnected, this)
        , fail_cb(OnDeviceFailed, this)
    {}

    static void OnDeviceConnected(void * context, Messaging::ExchangeManager & exchangeMgr,
                                  const Sessions::SessionHandle & session);

    static void OnDeviceFailed(void * context, const ScopedNodeId & peer, CHIP_ERROR err);
};

// ── Device-connected callback ─────────────────────────────────────────────────

void ReadContext::OnDeviceConnected(void * context, Messaging::ExchangeManager & exchangeMgr,
                                    const Sessions::SessionHandle & session)
{
    auto * ctx = static_cast<ReadContext *>(context);
    ctx->read_callback =
        std::make_unique<ReadCallbackWrapper>(ctx, ctx->is_subscription);

    auto interactionType = ctx->is_subscription ? ReadClient::InteractionType::Subscribe
                                                 : ReadClient::InteractionType::Read;

    auto * readClient = new ReadClient(InteractionModelEngine::GetInstance(), &exchangeMgr,
                                       *ctx->read_callback, interactionType);
    ctx->read_callback->read_client.reset(readClient);

    ReadPrepareParams params(session);
    params.mMinIntervalFloorSeconds     = ctx->min_interval_s;
    params.mMaxIntervalCeilingSeconds   = ctx->max_interval_s;

    CHIP_ERROR err = CHIP_NO_ERROR;

    if (ctx->is_event_sub)
    {
        EventPathParams evtPath;
        evtPath.mEndpointId = ctx->endpoint_id;
        evtPath.mClusterId  = ctx->cluster_id;
        evtPath.mEventId    = ctx->event_id;

        params.mpEventPathParamsList     = &evtPath;
        params.mEventPathParamsListSize  = 1;

        err = ctx->is_subscription ? readClient->SendSubscribeRequest(params)
                                   : readClient->SendRequest(params);
    }
    else
    {
        AttributePathParams attrPath;
        attrPath.mEndpointId  = ctx->endpoint_id;
        attrPath.mClusterId   = ctx->cluster_id;
        attrPath.mAttributeId = ctx->attribute_id;

        params.mpAttributePathParamsList    = &attrPath;
        params.mAttributePathParamsListSize = 1;

        err = ctx->is_subscription ? readClient->SendSubscribeRequest(params)
                                   : readClient->SendRequest(params);
    }

    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        ctx->read_callback.reset(); // destroys ReadClient
        if (ctx->is_subscription)
            g_live_subscriptions.erase(static_cast<void *>(ctx));
        delete ctx;
    }
    // On success, the SDK calls our Callback methods until OnDone.
}

void ReadContext::OnDeviceFailed(void * context, const ScopedNodeId & /* peer */, CHIP_ERROR err)
{
    auto * ctx = static_cast<ReadContext *>(context);
    PostBridgeError(ctx->result_port, err);
    if (ctx->is_subscription)
        g_live_subscriptions.erase(static_cast<void *>(ctx));
    delete ctx;
}

// ── ReadCallbackWrapper methods ───────────────────────────────────────────────

void ReadCallbackWrapper::OnAttributeData(const ConcreteDataAttributePath & path,
                                          TLV::TLVReader * data, const StatusIB & status)
{
    if (!status.IsSuccess() || data == nullptr)
        return;

    // Copy TLV element into a local buffer using TLVWriter.
    constexpr size_t kMaxTlvBuf = 4096;
    uint8_t tlv_buf[kMaxTlvBuf];
    TLV::TLVWriter writer;
    writer.Init(tlv_buf, kMaxTlvBuf);

    if (writer.CopyElement(TLV::AnonymousTag(), *data) != CHIP_NO_ERROR)
        return;

    writer.Finalize();

    uint32_t dataVersion = path.mDataVersion.HasValue() ? path.mDataVersion.Value() : 0u;
    auto payload = TlvDecoder::DecodeToPayload(
        tlv_buf, writer.GetLengthWritten(), ctx_->node_id,
        static_cast<uint16_t>(path.mEndpointId),
        static_cast<uint32_t>(path.mClusterId),
        static_cast<uint32_t>(path.mAttributeId), dataVersion);

    PostTaggedPayload(ctx_->result_port, kDiscriminatorAttributeReport, payload.data(),
                      static_cast<intptr_t>(payload.size()));
}

void ReadCallbackWrapper::OnEventData(const EventHeader & header, TLV::TLVReader * data,
                                      const StatusIB * /* status */)
{
    if (data == nullptr)
        return;

    constexpr size_t kMaxTlvBuf = 4096;
    uint8_t tlv_buf[kMaxTlvBuf];
    TLV::TLVWriter writer;
    writer.Init(tlv_buf, kMaxTlvBuf);

    if (writer.CopyElement(TLV::AnonymousTag(), *data) != CHIP_NO_ERROR)
        return;

    writer.Finalize();

    // Wire format: node_id(8) ep(2) cluster(4) event(4) event_number(8)
    //              priority(1) timestamp_ms(8) tlv(N)
    const size_t header_size = 8 + 2 + 4 + 4 + 8 + 1 + 8;
    size_t tlv_len           = writer.GetLengthWritten();
    std::vector<uint8_t> payload(header_size + tlv_len);
    size_t off = 0;

    std::memcpy(payload.data() + off, &ctx_->node_id, 8);
    off += 8;
    uint16_t ep = static_cast<uint16_t>(header.mPath.mEndpointId);
    std::memcpy(payload.data() + off, &ep, 2);
    off += 2;
    uint32_t clusterId = static_cast<uint32_t>(header.mPath.mClusterId);
    std::memcpy(payload.data() + off, &clusterId, 4);
    off += 4;
    uint32_t eventId = static_cast<uint32_t>(header.mPath.mEventId);
    std::memcpy(payload.data() + off, &eventId, 4);
    off += 4;
    uint64_t eventNumber = static_cast<uint64_t>(header.mEventNumber);
    std::memcpy(payload.data() + off, &eventNumber, 8);
    off += 8;
    uint8_t priority = static_cast<uint8_t>(header.mPriorityLevel);
    payload[off++]   = priority;
    uint64_t ts_ms   = header.mTimestamp.mValue;
    std::memcpy(payload.data() + off, &ts_ms, 8);
    off += 8;
    if (tlv_len > 0)
        std::memcpy(payload.data() + off, tlv_buf, tlv_len);

    PostTaggedPayload(ctx_->result_port, kDiscriminatorEventReport, payload.data(),
                      static_cast<intptr_t>(payload.size()));
}

void ReadCallbackWrapper::OnError(CHIP_ERROR error)
{
    PostBridgeError(ctx_->result_port, error);
}

void ReadCallbackWrapper::OnDone(ReadClient * /* client */)
{
    if (!is_subscription_)
    {
        PostSentinel(ctx_->result_port);
        // Schedule deletion — we can't delete here because ctx_ owns us.
        DeviceLayer::PlatformMgr().ScheduleWork(
            [](intptr_t ptr) { delete reinterpret_cast<ReadContext *>(ptr); },
            reinterpret_cast<intptr_t>(ctx_));
    }
    else
    {
        // Subscription terminated naturally.
        if (g_live_subscriptions.erase(static_cast<void *>(ctx_)) > 0)
        {
            PostTaggedPayload(ctx_->result_port, kDiscriminatorSubscriptionTerminated, nullptr,
                              0);
            DeviceLayer::PlatformMgr().ScheduleWork(
                [](intptr_t ptr) { delete reinterpret_cast<ReadContext *>(ptr); },
                reinterpret_cast<intptr_t>(ctx_));
        }
    }
}

void ReadCallbackWrapper::OnSubscriptionEstablished(SubscriptionId /* id */)
{
    PostTaggedPayload(ctx_->result_port, kDiscriminatorSubscriptionEstablished, nullptr, 0);
}

// ═════════════════════════════════════════════════════════════════════════════
// WriteClient callback
// ═════════════════════════════════════════════════════════════════════════════

struct WriteContext;

class WriteCallbackWrapper : public WriteClient::Callback
{
public:
    explicit WriteCallbackWrapper(WriteContext * ctx) : ctx_(ctx) {}

    std::unique_ptr<WriteClient> write_client;

    void OnResponse(const WriteClient *, const ConcreteDataAttributePath &,
                    StatusIB status) override;
    void OnError(const WriteClient *, CHIP_ERROR error) override;
    void OnDone(WriteClient *) override;

private:
    WriteContext * ctx_;
    bool responded_ = false;
};

struct WriteContext
{
    CommissioningBridge * bridge  = nullptr;
    NodeId node_id                = 0;
    EndpointId endpoint_id        = 0;
    ClusterId cluster_id          = 0;
    AttributeId attribute_id      = 0;
    std::vector<uint8_t> tlv_value;
    Dart_Port result_port         = 0;

    Callback::Callback<OnDeviceConnected> connected_cb;
    Callback::Callback<OnDeviceConnectionFailure> fail_cb;
    std::unique_ptr<WriteCallbackWrapper> write_callback;

    WriteContext()
        : connected_cb(OnDeviceConnected, this)
        , fail_cb(OnDeviceFailed, this)
    {}

    static void OnDeviceConnected(void * context, Messaging::ExchangeManager & exchangeMgr,
                                  const Sessions::SessionHandle & session);
    static void OnDeviceFailed(void * context, const ScopedNodeId & peer, CHIP_ERROR err);
};

void WriteContext::OnDeviceConnected(void * context, Messaging::ExchangeManager & exchangeMgr,
                                     const Sessions::SessionHandle & session)
{
    auto * ctx = static_cast<WriteContext *>(context);
    ctx->write_callback = std::make_unique<WriteCallbackWrapper>(ctx);

    auto * writeClient =
        new WriteClient(&exchangeMgr, ctx->write_callback.get(), NullOptional /* timedWriteTimeout */);
    ctx->write_callback->write_client.reset(writeClient);

    ConcreteDataAttributePath path(ctx->endpoint_id, ctx->cluster_id, ctx->attribute_id);

    CHIP_ERROR err = writeClient->PrepareAttribute(path);
    if (err == CHIP_NO_ERROR)
    {
        auto * writer = writeClient->GetAttributeDataIBTLVWriter();
        if (writer != nullptr && !ctx->tlv_value.empty())
        {
            TLV::TLVReader reader;
            reader.Init(ctx->tlv_value.data(),
                        static_cast<uint32_t>(ctx->tlv_value.size()));
            if (reader.Next() == CHIP_NO_ERROR)
                (void) writer->CopyElement(TLV::AnonymousTag(), reader);
        }
        err = writeClient->FinishAttribute();
    }

    if (err == CHIP_NO_ERROR)
        err = writeClient->SendWriteRequest(session);

    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        ctx->write_callback.reset();
        delete ctx;
    }
}

void WriteContext::OnDeviceFailed(void * context, const ScopedNodeId & /* peer */, CHIP_ERROR err)
{
    auto * ctx = static_cast<WriteContext *>(context);
    PostBridgeError(ctx->result_port, err);
    delete ctx;
}

void WriteCallbackWrapper::OnResponse(const WriteClient *, const ConcreteDataAttributePath &,
                                      StatusIB status)
{
    if (responded_)
        return;
    responded_             = true;
    uint32_t code          = status.IsSuccess() ? 0u : static_cast<uint32_t>(status.mStatus);
    std::vector<uint8_t> payload(4);
    std::memcpy(payload.data(), &code, 4);
    PostTaggedPayload(ctx_->result_port, kDiscriminatorWriteResponse, payload.data(), 4);
}

void WriteCallbackWrapper::OnError(const WriteClient *, CHIP_ERROR error)
{
    if (!responded_)
    {
        responded_ = true;
        PostBridgeError(ctx_->result_port, error);
    }
}

void WriteCallbackWrapper::OnDone(WriteClient *)
{
    DeviceLayer::PlatformMgr().ScheduleWork(
        [](intptr_t ptr) { delete reinterpret_cast<WriteContext *>(ptr); },
        reinterpret_cast<intptr_t>(ctx_));
}

// ═════════════════════════════════════════════════════════════════════════════
// CommandSender callback
// ═════════════════════════════════════════════════════════════════════════════

struct CommandContext;

class CommandCallbackWrapper : public CommandSender::Callback
{
public:
    explicit CommandCallbackWrapper(CommandContext * ctx) : ctx_(ctx) {}

    std::unique_ptr<CommandSender> command_sender;

    void OnResponse(CommandSender *, const ConcreteCommandPath &, const StatusIB &,
                    TLV::TLVReader *) override;
    void OnError(const CommandSender *, CHIP_ERROR error) override;
    void OnDone(CommandSender *) override;

private:
    CommandContext * ctx_;
    bool responded_ = false;
};

struct CommandContext
{
    CommissioningBridge * bridge = nullptr;
    NodeId node_id               = 0;
    EndpointId endpoint_id       = 0;
    ClusterId cluster_id         = 0;
    CommandId command_id         = 0;
    std::vector<uint8_t> fields_tlv;
    Dart_Port result_port = 0;

    Callback::Callback<OnDeviceConnected> connected_cb;
    Callback::Callback<OnDeviceConnectionFailure> fail_cb;
    std::unique_ptr<CommandCallbackWrapper> cmd_callback;

    CommandContext()
        : connected_cb(OnDeviceConnected, this)
        , fail_cb(OnDeviceFailed, this)
    {}

    static void OnDeviceConnected(void * context, Messaging::ExchangeManager & exchangeMgr,
                                  const Sessions::SessionHandle & session);
    static void OnDeviceFailed(void * context, const ScopedNodeId & peer, CHIP_ERROR err);
};

void CommandContext::OnDeviceConnected(void * context, Messaging::ExchangeManager & exchangeMgr,
                                       const Sessions::SessionHandle & session)
{
    auto * ctx = static_cast<CommandContext *>(context);
    ctx->cmd_callback = std::make_unique<CommandCallbackWrapper>(ctx);

    auto * cmdSender = new CommandSender(ctx->cmd_callback.get(), &exchangeMgr,
                                         false /* isTimedRequest */, false /* suppressResponse */);
    ctx->cmd_callback->command_sender.reset(cmdSender);

    CommandPathParams cmdPath(ctx->endpoint_id, /* groupId= */ 0, ctx->cluster_id,
                              ctx->command_id, CommandPathFlags::kEndpointIdValid);

    CHIP_ERROR err = cmdSender->PrepareCommand(cmdPath);
    if (err == CHIP_NO_ERROR)
    {
        if (!ctx->fields_tlv.empty())
        {
            auto * writer = cmdSender->GetCommandDataIBTLVWriter();
            if (writer != nullptr)
            {
                TLV::TLVReader reader;
                reader.Init(ctx->fields_tlv.data(),
                            static_cast<uint32_t>(ctx->fields_tlv.size()));
                if (reader.Next() == CHIP_NO_ERROR)
                    (void) writer->CopyElement(TLV::AnonymousTag(), reader);
            }
        }
        err = cmdSender->FinishCommand(NullOptional);
    }

    if (err == CHIP_NO_ERROR)
        err = cmdSender->SendCommandRequest(session, NullOptional);

    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        ctx->cmd_callback.reset();
        delete ctx;
    }
}

void CommandContext::OnDeviceFailed(void * context, const ScopedNodeId & /* peer */, CHIP_ERROR err)
{
    auto * ctx = static_cast<CommandContext *>(context);
    PostBridgeError(ctx->result_port, err);
    delete ctx;
}

void CommandCallbackWrapper::OnResponse(CommandSender *, const ConcreteCommandPath & /* path */,
                                         const StatusIB & status, TLV::TLVReader * /* data */)
{
    if (responded_)
        return;
    responded_    = true;
    uint32_t code = status.IsSuccess() ? 0u : static_cast<uint32_t>(status.mStatus);
    PostTaggedPayload(ctx_->result_port, kDiscriminatorCommandResponse,
                      reinterpret_cast<const uint8_t *>(&code), 4);
}

void CommandCallbackWrapper::OnError(const CommandSender *, CHIP_ERROR error)
{
    if (!responded_)
    {
        responded_ = true;
        PostBridgeError(ctx_->result_port, error);
    }
}

void CommandCallbackWrapper::OnDone(CommandSender *)
{
    DeviceLayer::PlatformMgr().ScheduleWork(
        [](intptr_t ptr) { delete reinterpret_cast<CommandContext *>(ptr); },
        reinterpret_cast<intptr_t>(ctx_));
}

// ═════════════════════════════════════════════════════════════════════════════
// AttributeBridge — public API
// ═════════════════════════════════════════════════════════════════════════════

AttributeBridge::AttributeBridge(CommissioningBridge * commissioner)
    : commissioner_(commissioner)
{}

// ── ScheduleWork shims ────────────────────────────────────────────────────────

static void DoReadAttribute(intptr_t context)
{
    auto * ctx = reinterpret_cast<ReadContext *>(context);
    CHIP_ERROR err =
        ctx->bridge->GetCommissioner().GetConnectedDevice(ctx->node_id, &ctx->connected_cb,
                                                          &ctx->fail_cb);
    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        delete ctx;
    }
}

void AttributeBridge::ReadAttribute(uint64_t node_id, uint16_t endpoint_id,
                                    uint32_t cluster_id, uint32_t attribute_id,
                                    Dart_Port result_port)
{
    auto * ctx       = new ReadContext();
    ctx->bridge      = commissioner_;
    ctx->node_id     = static_cast<NodeId>(node_id);
    ctx->endpoint_id = static_cast<EndpointId>(endpoint_id);
    ctx->cluster_id  = static_cast<ClusterId>(cluster_id);
    ctx->attribute_id = static_cast<AttributeId>(attribute_id);
    ctx->result_port  = result_port;

    (void) DeviceLayer::PlatformMgr().ScheduleWork(DoReadAttribute,
                                                    reinterpret_cast<intptr_t>(ctx));
}

static void DoWriteAttribute(intptr_t context)
{
    auto * ctx = reinterpret_cast<WriteContext *>(context);
    CHIP_ERROR err =
        ctx->bridge->GetCommissioner().GetConnectedDevice(ctx->node_id, &ctx->connected_cb,
                                                          &ctx->fail_cb);
    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        delete ctx;
    }
}

void AttributeBridge::WriteAttribute(uint64_t node_id, uint16_t endpoint_id,
                                     uint32_t cluster_id, uint32_t attribute_id,
                                     const uint8_t * tlv_buf, int32_t tlv_len,
                                     Dart_Port result_port)
{
    auto * ctx        = new WriteContext();
    ctx->bridge       = commissioner_;
    ctx->node_id      = static_cast<NodeId>(node_id);
    ctx->endpoint_id  = static_cast<EndpointId>(endpoint_id);
    ctx->cluster_id   = static_cast<ClusterId>(cluster_id);
    ctx->attribute_id = static_cast<AttributeId>(attribute_id);
    ctx->result_port  = result_port;
    if (tlv_len > 0 && tlv_buf != nullptr)
        ctx->tlv_value.assign(tlv_buf, tlv_buf + tlv_len);

    (void) DeviceLayer::PlatformMgr().ScheduleWork(DoWriteAttribute,
                                                    reinterpret_cast<intptr_t>(ctx));
}

static void DoInvokeCommand(intptr_t context)
{
    auto * ctx = reinterpret_cast<CommandContext *>(context);
    CHIP_ERROR err =
        ctx->bridge->GetCommissioner().GetConnectedDevice(ctx->node_id, &ctx->connected_cb,
                                                          &ctx->fail_cb);
    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        delete ctx;
    }
}

void AttributeBridge::InvokeCommand(uint64_t node_id, uint16_t endpoint_id,
                                    uint32_t cluster_id, uint32_t command_id,
                                    const uint8_t * fields_tlv, int32_t tlv_len,
                                    Dart_Port result_port)
{
    auto * ctx       = new CommandContext();
    ctx->bridge      = commissioner_;
    ctx->node_id     = static_cast<NodeId>(node_id);
    ctx->endpoint_id = static_cast<EndpointId>(endpoint_id);
    ctx->cluster_id  = static_cast<ClusterId>(cluster_id);
    ctx->command_id  = static_cast<CommandId>(command_id);
    ctx->result_port = result_port;
    if (tlv_len > 0 && fields_tlv != nullptr)
        ctx->fields_tlv.assign(fields_tlv, fields_tlv + tlv_len);

    (void) DeviceLayer::PlatformMgr().ScheduleWork(DoInvokeCommand,
                                                    reinterpret_cast<intptr_t>(ctx));
}

static void DoSubscribeAttribute(intptr_t context)
{
    auto * ctx = reinterpret_cast<ReadContext *>(context);
    // Register as live before attempting connection.
    g_live_subscriptions.insert(static_cast<void *>(ctx));

    CHIP_ERROR err =
        ctx->bridge->GetCommissioner().GetConnectedDevice(ctx->node_id, &ctx->connected_cb,
                                                          &ctx->fail_cb);
    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        g_live_subscriptions.erase(static_cast<void *>(ctx));
        delete ctx;
    }
}

void * AttributeBridge::SubscribeAttribute(uint64_t node_id, uint16_t endpoint_id,
                                           uint32_t cluster_id, uint32_t attribute_id,
                                           uint16_t min_interval_s, uint16_t max_interval_s,
                                           Dart_Port reports_port)
{
    auto * ctx           = new ReadContext();
    ctx->bridge          = commissioner_;
    ctx->node_id         = static_cast<NodeId>(node_id);
    ctx->endpoint_id     = static_cast<EndpointId>(endpoint_id);
    ctx->cluster_id      = static_cast<ClusterId>(cluster_id);
    ctx->attribute_id    = static_cast<AttributeId>(attribute_id);
    ctx->result_port     = reports_port;
    ctx->is_subscription = true;
    ctx->min_interval_s  = min_interval_s;
    ctx->max_interval_s  = max_interval_s;

    (void) DeviceLayer::PlatformMgr().ScheduleWork(DoSubscribeAttribute,
                                                    reinterpret_cast<intptr_t>(ctx));
    return static_cast<void *>(ctx);
}

static void DoSubscribeEvent(intptr_t context)
{
    auto * ctx = reinterpret_cast<ReadContext *>(context);
    g_live_subscriptions.insert(static_cast<void *>(ctx));

    CHIP_ERROR err =
        ctx->bridge->GetCommissioner().GetConnectedDevice(ctx->node_id, &ctx->connected_cb,
                                                          &ctx->fail_cb);
    if (err != CHIP_NO_ERROR)
    {
        PostBridgeError(ctx->result_port, err);
        g_live_subscriptions.erase(static_cast<void *>(ctx));
        delete ctx;
    }
}

void * AttributeBridge::SubscribeEvent(uint64_t node_id, uint16_t endpoint_id,
                                       uint32_t cluster_id, uint32_t event_id,
                                       uint16_t min_interval_s, uint16_t max_interval_s,
                                       Dart_Port events_port)
{
    auto * ctx           = new ReadContext();
    ctx->bridge          = commissioner_;
    ctx->node_id         = static_cast<NodeId>(node_id);
    ctx->endpoint_id     = static_cast<EndpointId>(endpoint_id);
    ctx->cluster_id      = static_cast<ClusterId>(cluster_id);
    ctx->event_id        = static_cast<EventId>(event_id);
    ctx->result_port     = events_port;
    ctx->is_subscription = true;
    ctx->is_event_sub    = true;
    ctx->min_interval_s  = min_interval_s;
    ctx->max_interval_s  = max_interval_s;

    (void) DeviceLayer::PlatformMgr().ScheduleWork(DoSubscribeEvent,
                                                    reinterpret_cast<intptr_t>(ctx));
    return static_cast<void *>(ctx);
}

// ── Shutdown ──────────────────────────────────────────────────────────────────

void AttributeBridge::ShutdownSubscription(void * sub_handle)
{
    if (sub_handle == nullptr)
        return;

    struct ShutdownData
    {
        void * handle;
    };
    auto * work   = new ShutdownData{ sub_handle };

    (void) DeviceLayer::PlatformMgr().ScheduleWork(
        [](intptr_t ptr) {
            auto * data   = reinterpret_cast<ShutdownData *>(ptr);
            auto * handle = data->handle;
            delete data;

            if (g_live_subscriptions.erase(handle) == 0)
                return; // already terminated

            auto * ctx = static_cast<ReadContext *>(handle);
            // Abort the ReadClient (does not call OnDone).
            if (ctx->read_callback && ctx->read_callback->read_client)
                ctx->read_callback->read_client->Abort();

            PostTaggedPayload(ctx->result_port, kDiscriminatorSubscriptionTerminated, nullptr,
                              0);
            delete ctx;
        },
        reinterpret_cast<intptr_t>(work));
}

