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

// native_bridge.dart — MatterBridgeAbi implementation backed by real FFI.

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../matter_client.dart';
import 'bindings.dart';

/// MatterBridgeAbi implementation that delegates to the real native library
/// loaded via the Dart build hook's CodeAsset registration.
class NativeMatterBridge implements MatterBridgeAbi {
  NativeMatterBridge._();

  /// Load the native bridge library and initialise the Dart API DL.
  ///
  /// The library is located automatically by the Dart runtime via the
  /// CodeAsset registered by hooks/build.dart.
  static NativeMatterBridge load() {
    final lib = DynamicLibrary.open('libmatter_bridge.so');
    MatterBindings.ensureLoaded(lib);

    // Initialise the Dart API DL so the bridge can post to ReceivePorts
    final initDl = lib
        .lookupFunction<
          Void Function(Pointer<Void>),
          void Function(Pointer<Void>)
        >('matter_bridge_init');
    initDl(NativeApi.initializeApiDLData);

    return NativeMatterBridge._();
  }

  @override
  Object? controllerCreate(int eventsPort, String storagePath) {
    return MatterBindings.controllerCreate(eventsPort, storagePath);
  }

  @override
  void controllerDestroy(Object handle) {
    MatterBindings.controllerDestroy(handle as Pointer<Void>);
  }

  @override
  void commission(Object handle, int nodeId, String payload, int resultPort) {
    MatterBindings.commission(
      handle as Pointer<Void>,
      nodeId,
      payload,
      resultPort,
    );
  }

  @override
  void unpair(Object handle, int nodeId, int resultPort) {
    MatterBindings.unpair(handle as Pointer<Void>, nodeId, resultPort);
  }

  @override
  void readAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int resultPort,
  ) {
    MatterBindings.readAttribute(
      handle as Pointer<Void>,
      nodeId,
      endpointId,
      clusterId,
      attributeId,
      resultPort,
    );
  }

  @override
  void writeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    Uint8List tlvBuf,
    int resultPort,
  ) {
    final ptr = _allocUint8(tlvBuf);
    try {
      MatterBindings.writeAttribute(
        handle as Pointer<Void>,
        nodeId,
        endpointId,
        clusterId,
        attributeId,
        ptr,
        tlvBuf.length,
        resultPort,
      );
    } finally {
      calloc.free(ptr);
    }
  }

  @override
  void invokeCommand(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  ) {
    final ptr = _allocUint8(fieldsJson);
    try {
      MatterBindings.invokeCommand(
        handle as Pointer<Void>,
        nodeId,
        endpointId,
        clusterId,
        commandId,
        ptr,
        fieldsJson.length,
        resultPort,
      );
    } finally {
      calloc.free(ptr);
    }
  }

  @override
  Object? subscribeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int minInterval,
    int maxInterval,
    int reportsPort,
  ) {
    return MatterBindings.subscribeAttribute(
      handle as Pointer<Void>,
      nodeId,
      endpointId,
      clusterId,
      attributeId,
      minInterval,
      maxInterval,
      reportsPort,
    );
  }

  @override
  void subscriptionShutdown(Object subHandle) {
    MatterBindings.subscriptionShutdown(subHandle as Pointer<Void>);
  }

  @override
  Object? subscribeEvent(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int eventId,
    int minInterval,
    int maxInterval,
    int eventsPort,
  ) {
    return MatterBindings.subscribeEvent(
      handle as Pointer<Void>,
      nodeId,
      endpointId,
      clusterId,
      eventId,
      minInterval,
      maxInterval,
      eventsPort,
    );
  }

  @override
  void groupsAddGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    String groupName,
    int resultPort,
  ) {
    MatterBindings.groupsAddGroup(
      handle as Pointer<Void>,
      nodeId,
      endpointId,
      groupId,
      groupName,
      resultPort,
    );
  }

  @override
  void groupsRemoveGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {
    MatterBindings.groupsRemoveGroup(
      handle as Pointer<Void>,
      nodeId,
      endpointId,
      groupId,
      resultPort,
    );
  }

  @override
  void groupsViewGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {
    MatterBindings.groupsViewGroup(
      handle as Pointer<Void>,
      nodeId,
      endpointId,
      groupId,
      resultPort,
    );
  }

  @override
  void groupsGetMembership(
    Object handle,
    int nodeId,
    int endpointId,
    int resultPort,
  ) {
    MatterBindings.groupsGetMembership(
      handle as Pointer<Void>,
      nodeId,
      endpointId,
      resultPort,
    );
  }

  @override
  void groupKeySetWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List keySetJson,
    int resultPort,
  ) {
    final ptr = _allocUint8(keySetJson);
    try {
      MatterBindings.groupKeySetWrite(
        handle as Pointer<Void>,
        nodeId,
        endpointId,
        ptr,
        keySetJson.length,
        resultPort,
      );
    } finally {
      calloc.free(ptr);
    }
  }

  @override
  void groupKeyMapWrite(
    Object handle,
    int nodeId,
    int endpointId,
    Uint8List mapJson,
    int resultPort,
  ) {
    final ptr = _allocUint8(mapJson);
    try {
      MatterBindings.groupKeyMapWrite(
        handle as Pointer<Void>,
        nodeId,
        endpointId,
        ptr,
        mapJson.length,
        resultPort,
      );
    } finally {
      calloc.free(ptr);
    }
  }

  @override
  void groupInvokeCommand(
    Object handle,
    int groupId,
    int endpointId,
    int clusterId,
    int commandId,
    Uint8List fieldsJson,
    int resultPort,
  ) {
    final ptr = _allocUint8(fieldsJson);
    try {
      MatterBindings.groupInvokeCommand(
        handle as Pointer<Void>,
        groupId,
        endpointId,
        clusterId,
        commandId,
        ptr,
        fieldsJson.length,
        resultPort,
      );
    } finally {
      calloc.free(ptr);
    }
  }

  /// Allocate native memory and copy Uint8List data into it.
  static Pointer<Uint8> _allocUint8(Uint8List data) {
    final ptr = calloc<Uint8>(data.length);
    ptr.asTypedList(data.length).setAll(0, data);
    return ptr;
  }
}
