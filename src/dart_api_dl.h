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

// dart_api_dl.h — Dart API dynamic linking header.
//
// This is a minimal header providing the types and function declarations
// needed by the Matter bridge. The full version ships with the Dart SDK
// at runtime/include/dart_api_dl.h.
//
// At build time, the build hook adds the Dart SDK include path so that
// the real dart_api_dl.h is used instead of this file. This stub exists
// so that IDEs and static analysis can parse the bridge headers without
// the Dart SDK installed.

#pragma once

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef int64_t Dart_Port;

typedef enum {
    Dart_CObject_kNull = 0,
    Dart_CObject_kBool,
    Dart_CObject_kInt32,
    Dart_CObject_kInt64,
    Dart_CObject_kDouble,
    Dart_CObject_kString,
    Dart_CObject_kArray,
    Dart_CObject_kTypedData,
    Dart_CObject_kExternalTypedData,
    Dart_CObject_kSendPort,
    Dart_CObject_kCapability,
    Dart_CObject_kNativePointer,
    Dart_CObject_kUnsupported,
    Dart_CObject_kNumberOfTypes,
} Dart_CObject_Type;

typedef enum {
    Dart_TypedData_kByteData = 0,
    Dart_TypedData_kInt8,
    Dart_TypedData_kUint8,
    Dart_TypedData_kUint8Clamped,
    Dart_TypedData_kInt16,
    Dart_TypedData_kUint16,
    Dart_TypedData_kInt32,
    Dart_TypedData_kUint32,
    Dart_TypedData_kInt64,
    Dart_TypedData_kUint64,
    Dart_TypedData_kFloat32,
    Dart_TypedData_kFloat64,
    Dart_TypedData_kFloat32x4,
    Dart_TypedData_kInvalid,
} Dart_TypedData_Type;

typedef struct _Dart_CObject {
    Dart_CObject_Type type;
    union {
        bool as_bool;
        int32_t as_int32;
        int64_t as_int64;
        double as_double;
        const char* as_string;
        struct {
            Dart_TypedData_Type type;
            intptr_t length;
            const uint8_t* values;
        } as_typed_data;
        struct {
            Dart_TypedData_Type type;
            intptr_t length;
            uint8_t* data;
            void* peer;
            void (*callback)(void* isolate_callback_data, void* peer);
        } as_external_typed_data;
        struct {
            intptr_t length;
            struct _Dart_CObject** values;
        } as_array;
    } value;
} Dart_CObject;

typedef void (*Dart_NativeMessageHandler)(Dart_Port dest_port_id,
                                           Dart_CObject* message);

// Function pointer table populated by Dart_InitializeApiDL.
typedef struct {
    bool (*PostCObject)(Dart_Port port_id, Dart_CObject* message);
    bool (*PostInteger)(Dart_Port port_id, int64_t message);
    Dart_Port (*NewNativePort)(const char* name,
                                Dart_NativeMessageHandler handler,
                                bool handle_concurrently);
    bool (*CloseNativePort)(Dart_Port native_port_id);
} Dart_Api_DL;

// Initialise the dynamic linking table. Call once with the NativeApi.initializeApiDLData
// pointer from Dart before using any other function.
intptr_t Dart_InitializeApiDL(void* data);

// Post a Dart_CObject to a Dart ReceivePort.
bool Dart_PostCObject_DL(Dart_Port port_id, Dart_CObject* message);

// Post an integer to a Dart ReceivePort.
bool Dart_PostInteger_DL(Dart_Port port_id, int64_t message);

// Create a native port.
Dart_Port Dart_NewNativePort_DL(const char* name,
                                 Dart_NativeMessageHandler handler,
                                 bool handle_concurrently);

// Close a native port.
bool Dart_CloseNativePort_DL(Dart_Port native_port_id);

#ifdef __cplusplus
}
#endif
