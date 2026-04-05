//
//    Copyright (c) 2026 Joel Winarske
//
//    Licensed under the Apache License, Version 2.0 (the "License");
//    you may not use this file except in compliance with the License.
//    You may obtain a copy of the License at
//
//        http://www.apache.org/licenses/LICENSE-2.0
//
//    Unless required by applicable law or agreed to in writing, software
//    distributed under the License is distributed on an "AS IS" BASIS,
//    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//    See the License for the specific language governing permissions and
//    limitations under the License.
//

// bindings.dart
// coverage:ignore-file
// This file contains only @Native declarations. They are never executed
// in the test harness because MockMatterBridge replaces the real bridge.
// Coverage is tracked at the real bridge level via C++ lcov (flag: cpp).

import 'dart:ffi';

import 'package:ffi/ffi.dart';

typedef VoidPtr = Pointer<Void>;
typedef CharPtr = Pointer<Char>;
typedef Uint8Ptr = Pointer<Uint8>;

/// Low-level FFI bindings to the Matter bridge C ABI.
///
/// These functions are not called directly by application code. Use
/// [MatterClient] instead, which provides a safe async Dart API.
///
/// All functions match the signatures in `src/matter_bridge.h`.
class MatterBindings {
  MatterBindings._();

  static late final DynamicLibrary _lib;
  static bool _loaded = false;

  static void ensureLoaded(DynamicLibrary lib) {
    if (_loaded) return;
    _lib = lib;
    _loaded = true;

    _bridgeInit = _lib
        .lookupFunction<Void Function(VoidPtr), void Function(VoidPtr)>(
          'matter_bridge_init',
        );
    _controllerCreate = _lib
        .lookupFunction<
          VoidPtr Function(Int64, CharPtr),
          VoidPtr Function(int, CharPtr)
        >('matter_controller_create');
    _controllerDestroy = _lib
        .lookupFunction<Void Function(VoidPtr), void Function(VoidPtr)>(
          'matter_controller_destroy',
        );
    _commission = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, CharPtr, Int64),
          void Function(VoidPtr, int, CharPtr, int)
        >('matter_commission');
    _unpair = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Int64),
          void Function(VoidPtr, int, int)
        >('matter_unpair');
    _readAttribute = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Uint16, Uint32, Uint32, Int64),
          void Function(VoidPtr, int, int, int, int, int)
        >('matter_read_attribute');
    _writeAttribute = _lib
        .lookupFunction<
          Void Function(
            VoidPtr,
            Uint64,
            Uint16,
            Uint32,
            Uint32,
            Uint8Ptr,
            Int32,
            Int64,
          ),
          void Function(VoidPtr, int, int, int, int, Uint8Ptr, int, int)
        >('matter_write_attribute');
    _invokeCommand = _lib
        .lookupFunction<
          Void Function(
            VoidPtr,
            Uint64,
            Uint16,
            Uint32,
            Uint32,
            Uint8Ptr,
            Int32,
            Int64,
          ),
          void Function(VoidPtr, int, int, int, int, Uint8Ptr, int, int)
        >('matter_invoke_command');
    _subscribeAttribute = _lib
        .lookupFunction<
          VoidPtr Function(
            VoidPtr,
            Uint64,
            Uint16,
            Uint32,
            Uint32,
            Uint16,
            Uint16,
            Int64,
          ),
          VoidPtr Function(VoidPtr, int, int, int, int, int, int, int)
        >('matter_subscribe_attribute');
    _subscriptionShutdown = _lib
        .lookupFunction<Void Function(VoidPtr), void Function(VoidPtr)>(
          'matter_subscription_shutdown',
        );
    _subscribeEvent = _lib
        .lookupFunction<
          VoidPtr Function(
            VoidPtr,
            Uint64,
            Uint16,
            Uint32,
            Uint32,
            Uint16,
            Uint16,
            Int64,
          ),
          VoidPtr Function(VoidPtr, int, int, int, int, int, int, int)
        >('matter_subscribe_event');
    _groupsAddGroup = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Uint16, Uint16, CharPtr, Int64),
          void Function(VoidPtr, int, int, int, CharPtr, int)
        >('matter_groups_add_group');
    _groupsRemoveGroup = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Uint16, Uint16, Int64),
          void Function(VoidPtr, int, int, int, int)
        >('matter_groups_remove_group');
    _groupsViewGroup = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Uint16, Uint16, Int64),
          void Function(VoidPtr, int, int, int, int)
        >('matter_groups_view_group');
    _groupsGetMembership = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Uint16, Int64),
          void Function(VoidPtr, int, int, int)
        >('matter_groups_get_membership');
    _groupKeySetWrite = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Uint16, Uint8Ptr, Int32, Int64),
          void Function(VoidPtr, int, int, Uint8Ptr, int, int)
        >('matter_group_key_set_write');
    _groupKeyMapWrite = _lib
        .lookupFunction<
          Void Function(VoidPtr, Uint64, Uint16, Uint8Ptr, Int32, Int64),
          void Function(VoidPtr, int, int, Uint8Ptr, int, int)
        >('matter_group_key_map_write');
    _groupInvokeCommand = _lib
        .lookupFunction<
          Void Function(
            VoidPtr,
            Uint16,
            Uint16,
            Uint32,
            Uint32,
            Uint8Ptr,
            Int32,
            Int64,
          ),
          void Function(VoidPtr, int, int, int, int, Uint8Ptr, int, int)
        >('matter_group_invoke_command');
  }

  // Function pointers — populated by ensureLoaded()
  static late void Function(VoidPtr) _bridgeInit;
  static late VoidPtr Function(int, CharPtr) _controllerCreate;
  static late void Function(VoidPtr) _controllerDestroy;
  static late void Function(VoidPtr, int, CharPtr, int) _commission;
  static late void Function(VoidPtr, int, int) _unpair;
  static late void Function(VoidPtr, int, int, int, int, int) _readAttribute;
  static late void Function(VoidPtr, int, int, int, int, Uint8Ptr, int, int)
  _writeAttribute;
  static late void Function(VoidPtr, int, int, int, int, Uint8Ptr, int, int)
  _invokeCommand;
  static late VoidPtr Function(VoidPtr, int, int, int, int, int, int, int)
  _subscribeAttribute;
  static late void Function(VoidPtr) _subscriptionShutdown;
  static late VoidPtr Function(VoidPtr, int, int, int, int, int, int, int)
  _subscribeEvent;
  static late void Function(VoidPtr, int, int, int, CharPtr, int)
  _groupsAddGroup;
  static late void Function(VoidPtr, int, int, int, int) _groupsRemoveGroup;
  static late void Function(VoidPtr, int, int, int, int) _groupsViewGroup;
  static late void Function(VoidPtr, int, int, int) _groupsGetMembership;
  static late void Function(VoidPtr, int, int, Uint8Ptr, int, int)
  _groupKeySetWrite;
  static late void Function(VoidPtr, int, int, Uint8Ptr, int, int)
  _groupKeyMapWrite;
  static late void Function(VoidPtr, int, int, int, int, Uint8Ptr, int, int)
  _groupInvokeCommand;

  // ── Public static methods ──────────────────────────────────────────────────

  static void bridgeInit(VoidPtr data) => _bridgeInit(data);

  static VoidPtr controllerCreate(int eventsPort, String storagePath) {
    final pathPtr = storagePath.toNativeUtf8().cast<Char>();
    try {
      return _controllerCreate(eventsPort, pathPtr);
    } finally {
      calloc.free(pathPtr);
    }
  }

  static void controllerDestroy(VoidPtr handle) => _controllerDestroy(handle);

  static void commission(
    VoidPtr handle,
    int nodeId,
    String payload,
    int resultPort,
  ) {
    final payloadPtr = payload.toNativeUtf8().cast<Char>();
    try {
      _commission(handle, nodeId, payloadPtr, resultPort);
    } finally {
      calloc.free(payloadPtr);
    }
  }

  static void unpair(VoidPtr handle, int nodeId, int resultPort) =>
      _unpair(handle, nodeId, resultPort);

  static void readAttribute(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int resultPort,
  ) => _readAttribute(
    handle,
    nodeId,
    endpointId,
    clusterId,
    attributeId,
    resultPort,
  );

  static void writeAttribute(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    Uint8Ptr tlvBuf,
    int tlvLen,
    int resultPort,
  ) => _writeAttribute(
    handle,
    nodeId,
    endpointId,
    clusterId,
    attributeId,
    tlvBuf,
    tlvLen,
    resultPort,
  );

  static void invokeCommand(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8Ptr fieldsJson,
    int jsonLen,
    int resultPort,
  ) => _invokeCommand(
    handle,
    nodeId,
    endpointId,
    clusterId,
    commandId,
    fieldsJson,
    jsonLen,
    resultPort,
  );

  static VoidPtr subscribeAttribute(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int minInterval,
    int maxInterval,
    int reportsPort,
  ) => _subscribeAttribute(
    handle,
    nodeId,
    endpointId,
    clusterId,
    attributeId,
    minInterval,
    maxInterval,
    reportsPort,
  );

  static void subscriptionShutdown(VoidPtr handle) =>
      _subscriptionShutdown(handle);

  static VoidPtr subscribeEvent(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int eventId,
    int minInterval,
    int maxInterval,
    int eventsPort,
  ) => _subscribeEvent(
    handle,
    nodeId,
    endpointId,
    clusterId,
    eventId,
    minInterval,
    maxInterval,
    eventsPort,
  );

  static void groupsAddGroup(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int groupId,
    String groupName,
    int resultPort,
  ) {
    final namePtr = groupName.toNativeUtf8().cast<Char>();
    try {
      _groupsAddGroup(handle, nodeId, endpointId, groupId, namePtr, resultPort);
    } finally {
      calloc.free(namePtr);
    }
  }

  static void groupsRemoveGroup(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) => _groupsRemoveGroup(handle, nodeId, endpointId, groupId, resultPort);

  static void groupsViewGroup(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) => _groupsViewGroup(handle, nodeId, endpointId, groupId, resultPort);

  static void groupsGetMembership(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    int resultPort,
  ) => _groupsGetMembership(handle, nodeId, endpointId, resultPort);

  static void groupKeySetWrite(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    Uint8Ptr keySetJson,
    int jsonLen,
    int resultPort,
  ) => _groupKeySetWrite(
    handle,
    nodeId,
    endpointId,
    keySetJson,
    jsonLen,
    resultPort,
  );

  static void groupKeyMapWrite(
    VoidPtr handle,
    int nodeId,
    int endpointId,
    Uint8Ptr mapJson,
    int jsonLen,
    int resultPort,
  ) => _groupKeyMapWrite(
    handle,
    nodeId,
    endpointId,
    mapJson,
    jsonLen,
    resultPort,
  );

  static void groupInvokeCommand(
    VoidPtr handle,
    int groupId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8Ptr fieldsJson,
    int jsonLen,
    int resultPort,
  ) => _groupInvokeCommand(
    handle,
    groupId,
    endpointId,
    clusterId,
    commandId,
    fieldsJson,
    jsonLen,
    resultPort,
  );
}
