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

// tlv_decoder.h — TLV → typed payload decoder.
//
// Decodes Matter TLV (Tag-Length-Value) encoded data from the SDK's
// ReadClient into typed Glaze payloads for posting to Dart.

#pragma once

#include "matter_types.h"

#include <cstdint>
#include <string>
#include <variant>
#include <vector>

/// TLV element types matching the Matter specification.
enum class TlvType : uint8_t
{
    kSignedInt      = 0x00,
    kUnsignedInt    = 0x04,
    kBoolean        = 0x08,
    kFloat          = 0x0A,
    kDouble         = 0x0B,
    kUtf8String     = 0x0C,
    kOctetString    = 0x10,
    kNull           = 0x14,
    kStruct         = 0x15,
    kArray          = 0x16,
    kList           = 0x17,
    kEndOfContainer = 0x18,
};

/// Decoded TLV value — recursive variant via boxed struct.
struct TlvValue;

using TlvVariant = std::variant<std::nullptr_t, bool, int64_t, uint64_t, float, double, std::string, std::vector<uint8_t>,
                                std::vector<TlvValue>, std::vector<std::pair<std::string, TlvValue>>>;

struct TlvValue
{
    TlvVariant v;
    TlvValue() : v(nullptr) {}
    TlvValue(std::nullptr_t) : v(nullptr) {}
    TlvValue(bool b) : v(b) {}
    TlvValue(int64_t i) : v(i) {}
    TlvValue(uint64_t u) : v(u) {}
    TlvValue(float f) : v(f) {}
    TlvValue(double d) : v(d) {}
    TlvValue(std::string s) : v(std::move(s)) {}
    TlvValue(std::vector<uint8_t> bytes) : v(std::move(bytes)) {}
    TlvValue(std::vector<TlvValue> arr) : v(std::move(arr)) {}
    TlvValue(std::vector<std::pair<std::string, TlvValue>> obj) : v(std::move(obj)) {}
};

class TlvDecoder
{
public:
    /// Decode a TLV-encoded buffer into a Glaze-compatible JSON payload.
    /// Returns the decoded bytes suitable for posting to Dart.
    static std::vector<uint8_t> DecodeToPayload(const uint8_t * tlv_data, size_t tlv_length, uint64_t node_id, uint16_t endpoint_id,
                                                uint32_t cluster_id, uint32_t attribute_id, uint32_t data_version);

    /// Decode a single TLV value from a buffer.
    /// Advances `offset` past the decoded element.
    static TlvValue DecodeSingleValue(const uint8_t * data, size_t length, size_t & offset);

private:
    static int64_t DecodeSignedInt(const uint8_t * data, size_t length, size_t & offset, uint8_t width);
    static uint64_t DecodeUnsignedInt(const uint8_t * data, size_t length, size_t & offset, uint8_t width);
    static std::string DecodeString(const uint8_t * data, size_t length, size_t & offset);
    static std::vector<uint8_t> DecodeOctetString(const uint8_t * data, size_t length, size_t & offset);
};
