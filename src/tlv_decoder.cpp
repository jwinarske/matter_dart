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

// tlv_decoder.cpp — TLV decoder implementation.

#include "tlv_decoder.h"

#include <cstring>
#include <stdexcept>

// ── Public API ───────────────────────────────────────────────────────────────

std::vector<uint8_t> TlvDecoder::DecodeToPayload(
    const uint8_t* tlv_data, size_t tlv_length,
    uint64_t node_id, uint16_t endpoint_id,
    uint32_t cluster_id, uint32_t attribute_id,
    uint32_t data_version) {

    // Build the binary payload:
    //   [node_id:8][endpoint_id:2][cluster_id:4][attribute_id:4]
    //   [data_version:4][tlv_data:N]
    const size_t header_size = 8 + 2 + 4 + 4 + 4;
    std::vector<uint8_t> payload(header_size + tlv_length);

    size_t off = 0;
    std::memcpy(payload.data() + off, &node_id, 8);      off += 8;
    std::memcpy(payload.data() + off, &endpoint_id, 2);   off += 2;
    std::memcpy(payload.data() + off, &cluster_id, 4);    off += 4;
    std::memcpy(payload.data() + off, &attribute_id, 4);  off += 4;
    std::memcpy(payload.data() + off, &data_version, 4);  off += 4;

    if (tlv_length > 0 && tlv_data != nullptr) {
        std::memcpy(payload.data() + off, tlv_data, tlv_length);
    }

    return payload;
}

TlvValue TlvDecoder::DecodeSingleValue(
    const uint8_t* data, size_t length, size_t& offset) {
    if (offset >= length) {
        return nullptr;
    }

    const uint8_t control = data[offset++];
    const auto type = static_cast<TlvType>(control & 0x1F);
    const uint8_t tag_control = (control >> 5) & 0x07;

    // Skip tag bytes based on tag control
    switch (tag_control) {
        case 0: break;                    // anonymous
        case 1: offset += 1; break;       // context-specific (1-byte tag)
        case 2: offset += 2; break;       // common profile (2-byte tag)
        case 3: offset += 4; break;       // common profile (4-byte tag)
        case 4: offset += 2; break;       // implicit profile (2-byte tag)
        case 5: offset += 4; break;       // implicit profile (4-byte tag)
        case 6: offset += 6; break;       // fully-qualified (6-byte tag)
        case 7: offset += 8; break;       // fully-qualified (8-byte tag)
    }

    switch (type) {
        case TlvType::kBoolean:
            return (control & 0x01) != 0;

        case TlvType::kSignedInt: {
            const uint8_t width = 1 << (control & 0x03);
            return DecodeSignedInt(data, length, offset, width);
        }

        case TlvType::kUnsignedInt: {
            const uint8_t width = 1 << (control & 0x03);
            return DecodeUnsignedInt(data, length, offset, width);
        }

        case TlvType::kFloat: {
            if (offset + 4 > length) return nullptr;
            float val;
            std::memcpy(&val, data + offset, 4);
            offset += 4;
            return val;
        }

        case TlvType::kDouble: {
            if (offset + 8 > length) return nullptr;
            double val;
            std::memcpy(&val, data + offset, 8);
            offset += 8;
            return val;
        }

        case TlvType::kUtf8String:
            return DecodeString(data, length, offset);

        case TlvType::kOctetString:
            return DecodeOctetString(data, length, offset);

        case TlvType::kNull:
            return nullptr;

        case TlvType::kStruct:
        case TlvType::kArray:
        case TlvType::kList: {
            std::vector<TlvValue> elements;
            while (offset < length) {
                if (data[offset] == static_cast<uint8_t>(
                        TlvType::kEndOfContainer)) {
                    offset++;  // consume end-of-container
                    break;
                }
                elements.push_back(DecodeSingleValue(data, length, offset));
            }
            return elements;
        }

        case TlvType::kEndOfContainer:
            return nullptr;

        default:
            return nullptr;
    }
}

// ── Private helpers ──────────────────────────────────────────────────────────

int64_t TlvDecoder::DecodeSignedInt(
    const uint8_t* data, size_t length, size_t& offset, uint8_t width) {
    if (offset + width > length) return 0;

    int64_t val = 0;
    switch (width) {
        case 1: val = static_cast<int8_t>(data[offset]); break;
        case 2: {
            int16_t v;
            std::memcpy(&v, data + offset, 2);
            val = v;
            break;
        }
        case 4: {
            int32_t v;
            std::memcpy(&v, data + offset, 4);
            val = v;
            break;
        }
        case 8:
            std::memcpy(&val, data + offset, 8);
            break;
    }
    offset += width;
    return val;
}

uint64_t TlvDecoder::DecodeUnsignedInt(
    const uint8_t* data, size_t length, size_t& offset, uint8_t width) {
    if (offset + width > length) return 0;

    uint64_t val = 0;
    switch (width) {
        case 1: val = data[offset]; break;
        case 2: {
            uint16_t v;
            std::memcpy(&v, data + offset, 2);
            val = v;
            break;
        }
        case 4: {
            uint32_t v;
            std::memcpy(&v, data + offset, 4);
            val = v;
            break;
        }
        case 8:
            std::memcpy(&val, data + offset, 8);
            break;
    }
    offset += width;
    return val;
}

std::string TlvDecoder::DecodeString(
    const uint8_t* data, size_t length, size_t& offset) {
    if (offset + 1 > length) return "";
    // String length is encoded as 1/2/4/8 bytes depending on element type
    // For simplicity, read 1-byte length first
    const uint8_t str_len = data[offset++];
    if (offset + str_len > length) return "";
    std::string result(reinterpret_cast<const char*>(data + offset), str_len);
    offset += str_len;
    return result;
}

std::vector<uint8_t> TlvDecoder::DecodeOctetString(
    const uint8_t* data, size_t length, size_t& offset) {
    if (offset + 1 > length) return {};
    const uint8_t str_len = data[offset++];
    if (offset + str_len > length) return {};
    std::vector<uint8_t> result(data + offset, data + offset + str_len);
    offset += str_len;
    return result;
}
