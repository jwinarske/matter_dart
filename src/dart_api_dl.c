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

// dart_api_dl.c — Dart API dynamic linking support.
//
// This file must be compiled as C (not C++) to match the Dart SDK's
// dart_api_dl.h expectations. It provides the Dart_InitializeApiDL
// function and the function pointer table used by Dart_PostCObject_DL.
//
// Source: adapted from the Dart SDK's runtime/include/dart_api_dl.c.
// The canonical version ships with the Dart SDK; this copy is included
// for builds that don't have the SDK source tree available.

#include "dart_api_dl.h"

#include <string.h>

static Dart_Api_DL dart_api_dl;

intptr_t Dart_InitializeApiDL(void* data) {
    if (data == NULL) return -1;

    Dart_Api_DL* api = (Dart_Api_DL*)data;

    // Copy the function pointer table
    memcpy(&dart_api_dl, api, sizeof(Dart_Api_DL));

    return 0;
}

bool Dart_PostCObject_DL(Dart_Port port_id, Dart_CObject* message) {
    return dart_api_dl.PostCObject(port_id, message);
}

bool Dart_PostInteger_DL(Dart_Port port_id, int64_t message) {
    return dart_api_dl.PostInteger(port_id, message);
}

Dart_Port Dart_NewNativePort_DL(const char* name,
                                 Dart_NativeMessageHandler handler,
                                 bool handle_concurrently) {
    return dart_api_dl.NewNativePort(name, handler, handle_concurrently);
}

bool Dart_CloseNativePort_DL(Dart_Port native_port_id) {
    return dart_api_dl.CloseNativePort(native_port_id);
}
