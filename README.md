# matter_dart

[![pub package](https://img.shields.io/pub/v/matter_dart.svg)](https://pub.dev/packages/matter_dart)
[![codecov](https://codecov.io/gh/meta-flutter/workspace-automation/branch/v2.0/graph/badge.svg)](https://codecov.io/gh/meta-flutter/workspace-automation)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

Dart controller bridge for the [Matter](https://csa-iot.org/all-solutions/matter/)
smart home protocol. Built on the
[connectedhomeip](https://github.com/project-chip/connectedhomeip) C++ SDK via
Dart build hooks.

## Features

- **Commission** devices via QR code or manual pairing code
- **Read/write** attributes on any cluster and endpoint
- **Subscribe** to attribute and event reports (zero-copy delivery)
- **Group multicast** commands to multiple devices simultaneously
- **Typed cluster accessors** for OnOff, LevelControl, ColorControl,
  DoorLock, Thermostat, WindowCovering, and Groups
- **TLV codec** for encoding/decoding Matter TLV payloads

## Coverage

| Layer | Target |
|-------|--------|
| Dart public API | 95-98% |
| C++ bridge (GoogleTest) | 88-92% |
| Combined reportable | 88-92% |

## Platforms

- Linux (x86_64, arm64)
- macOS (x86_64, arm64)

## Quick Start

```dart
import 'package:matter_dart/matter_dart.dart';

void main() async {
  final client = await MatterClient.create(
      storagePath: '/tmp/matter_dart');

  // Commission a device
  final node = await client.commission(
      nodeId: 0x1234, setupPayload: 'MT:-24J0AFN00KA0648G00');

  // Read OnOff state
  final report = await node.readAttribute(
      endpointId: 1, clusterId: 0x0006, attributeId: 0x0000);
  print('OnOff: ${report.value}');

  // Group multicast
  final group = client.group(groupId: 0x01);
  await group.onOff.toggle(endpoint: 1);

  await client.close();
}
```

## Setup

### Prerequisites

- Dart SDK >= 3.10.0
- Python 3.10+, git
- clang++ 14 or later (or gcc/g++)
- ~8 GB disk space for the Matter SDK + build artifacts

### Building the Matter SDK (Fedora)

#### 1. Install system dependencies

```bash
sudo dnf install -y git gcc g++ pkg-config cmake ninja-build curl \
  openssl-devel dbus-devel glib2-devel avahi-devel \
  python3-devel python3-pip python3-venv \
  unzip readline-devel libevent-devel \
  gobject-introspection-devel cairo-devel \
  clang clang-tools-extra
```

#### 2. Clone the Matter SDK

```bash
mkdir -p ~/.matter
git clone --depth=1 \
  https://github.com/project-chip/connectedhomeip \
  ~/.matter/connectedhomeip
cd ~/.matter/connectedhomeip
git submodule update --init --recursive
```

The recursive submodule init takes ~10 minutes and is required — nested
dependencies (ot-commissioner, mbedtls, etc.) will be missing without it.

#### 3. Bootstrap the build environment

This downloads GN, Ninja, and sets up a Python virtualenv with SDK
dependencies. Takes 2-5 minutes on first run.

```bash
source scripts/bootstrap.sh
source scripts/activate.sh
```

On subsequent shells, only `activate.sh` is needed:

```bash
source ~/.matter/connectedhomeip/scripts/activate.sh
```

#### 4. Build the controller library

On native aarch64 hosts (e.g. ARM64 Fedora, Raspberry Pi), the SDK's GN
config defaults to the `aarch64-linux-gnu-` cross-compiler prefix. Patch
it to use the native toolchain:

```bash
sed -i 's|_toolprefix = "aarch64-linux-gnu-"|_toolprefix = ""|' \
  build/toolchain/linux/BUILD.gn
```

Then generate and build:

```bash
gn gen out/controller_lib --args=' \
  chip_build_controller=true \
  is_debug=false \
  chip_detail_logging=false \
  chip_progress_logging=true \
  enable_rtti=false \
  chip_build_tests=false \
  chip_build_tools=false'

ninja -C out/controller_lib src/controller:controller
```

First build takes 15-45 minutes. Subsequent builds are incremental.

#### 5. Verify

```bash
ls -lh out/controller_lib/obj/src/controller/lib/libChipController.a
```

### Building the bridge library

After the SDK is built, compile `libmatter_bridge.so` from the
`matter_dart` directory. The Dart SDK headers are required for
`dart_api_dl.h` — the bridge uses `Dart_PostCObject_DL` to deliver
messages to Dart ReceivePorts.

```bash
cd /path/to/matter_dart

SDK=/path/to/connectedhomeip
B=$SDK/out/controller_lib/obj
DART_SDK=/path/to/flutter/bin/cache/dart-sdk  # or $(dirname $(which dart))/..

# Step 1: compile dart_api_dl.c as C (not C++)
gcc -fPIC -O2 -I$DART_SDK/include \
  -c $DART_SDK/include/dart_api_dl.c -o dart_api_dl.o

# Step 2: compile bridge C++ and link everything
g++ -std=c++17 -fPIC -shared -O2 \
  -DCHIP_HAVE_CONFIG_H \
  -I$DART_SDK/include \
  -I$SDK/src -I$SDK/src/include -I$SDK/src/lib \
  -I$SDK/src/app -I$SDK/src/controller \
  -I$SDK/third_party/nlassert/repo/include \
  -I$SDK/third_party/nlio/repo/include \
  -I$SDK/zzz_generated/app-common \
  -I$SDK/config/standalone \
  -Isrc \
  src/matter_bridge.cpp \
  src/commissioning_bridge.cpp \
  src/tlv_decoder.cpp \
  src/group_bridge.cpp \
  dart_api_dl.o \
  -o libmatter_bridge.so \
  $B/src/controller/lib/libChipController.a \
  $B/src/app/lib/libCHIPDataModel.a \
  $B/src/app/common/lib/libClusterObjects.a \
  $B/src/app/lib/attribute-access.a \
  $B/src/app/lib/interaction-model.a \
  $B/src/app/server/lib/libCHIPAppServer.a \
  $B/src/messaging/lib/libMessagingLayer.a \
  $B/src/transport/lib/libTransportLayer.a \
  $B/src/transport/raw/lib/libRawTransport.a \
  $B/src/crypto/lib/libChipCrypto.a \
  $B/src/system/lib/libSystemLayer.a \
  $B/src/platform/lib/libDeviceLayer.a \
  $B/src/platform/Linux/lib/Linux.a \
  $B/src/inet/lib/libInetLayer.a \
  $B/src/lib/support/lib/libSupportLayer.a \
  $B/src/lib/core/lib/libChipCore.a \
  $B/src/credentials/lib/libCredentials.a \
  $B/src/protocols/lib/libChipProtocols.a \
  $B/src/protocols/secure_channel/lib/libSecureChannel.a \
  $B/src/protocols/secure_channel/lib/libSecureChannelTypes.a \
  $B/src/protocols/bdx/lib/libBdx.a \
  $B/src/protocols/interaction_model/lib/libInteractionModel.a \
  $B/src/setup_payload/lib/libSetupPayload.a \
  $B/src/lib/asn1/lib/libASN1.a \
  $B/src/lib/dnssd/lib/dnssd.a \
  $B/src/lib/dnssd/minimal_mdns/lib/minimal_mdns.a \
  $B/src/lib/dnssd/minimal_mdns/core/lib/core.a \
  $B/src/lib/dnssd/minimal_mdns/records/lib/records.a \
  $B/src/lib/dnssd/minimal_mdns/responders/lib/responders.a \
  $B/src/lib/dnssd/minimal_mdns/lib/default_policy.a \
  $B/src/lib/address_resolve/lib/address_resolve.a \
  $B/src/access/lib/libaccess.a \
  $B/src/ble/lib/libBleLayer.a \
  $B/src/tracing/lib/tracing.a \
  $B/src/wifipaf/lib/libWiFiPAFLayer.a \
  $B/src/platform/Linux/dbus/bluez/lib/bluez.a \
  $B/src/platform/Linux/dbus/openthread/lib/openthread.a \
  $B/src/platform/Linux/dbus/wpa/lib/wpa.a \
  $B/third_party/ot-commissioner/lib/ot-commissioner.a \
  $B/third_party/ot-commissioner/lib/ot_commissioner_mbedtls.a \
  -lpthread -ldl -latomic -lgio-2.0 -lglib-2.0 -lgobject-2.0 \
  -lavahi-client -lavahi-common -levent -lssl -lcrypto
```

> **Note:** `dart_api_dl.c` must be compiled as C (with `gcc`), not C++.
> The Dart SDK's source uses C function pointer casts that are invalid in C++.

### Running examples

Use `LD_LIBRARY_PATH` to point at the directory containing
`libmatter_bridge.so`:

```bash
LD_LIBRARY_PATH=. dart run example/commission_device.dart 'MT:-24J0AFN00KA0648G00'
LD_LIBRARY_PATH=. dart run example/subscribe.dart
LD_LIBRARY_PATH=. dart run example/groups/setup_group.dart
LD_LIBRARY_PATH=. dart run example/groups/group_command.dart
```

### Using environment variables

To skip the automatic SDK build in the Dart build hook:

```bash
export MATTER_SDK_PATH=/path/to/connectedhomeip
export MATTER_BUILD_DIR=/path/to/connectedhomeip/out/controller_lib
export MATTER_SKIP_BUILD=1
```

### Flutter example app

```bash
cd example/flutter_matter_app
LD_LIBRARY_PATH=../.. flutter run -d linux
```

## Architecture

```
[Matter SDK C++ event loop]
        |  Dart_PostCObject_DL
[C ABI bridge - src/matter_bridge.cpp]
        |  kExternalTypedData -> ReceivePort
[Dart FFI layer - lib/src/ffi/]
        |  typed Dart objects
[Public API - lib/src/]
```

All attribute reports and event subscriptions arrive as C++ callbacks on the
Matter SDK's event loop thread. They are forwarded to Dart via
`Dart_PostCObject_DL` with zero additional allocation per report.

## Supported Clusters

| Cluster | ID | Operations |
|---------|----|------------|
| OnOff | 0x0006 | on, off, toggle, subscribe |
| Level Control | 0x0008 | moveToLevel, subscribe |
| Color Control | 0x0300 | hue/saturation, XY, color temp |
| Door Lock | 0x0101 | lock, unlock, unlockWithTimeout |
| Thermostat | 0x0201 | setpoint raise/lower, subscribe |
| Window Covering | 0x0102 | up, down, stop, goToLiftPercentage |
| Basic Information | 0x0028 | vendor/product name, IDs |
| Groups | 0x0004 | add, remove, view, getMembership |
| GroupKeyManagement | 0x003F | keySetWrite, keyMapWrite |

## Group Multicast

Matter groups allow sending a single command to all devices in a group via
IPv6 multicast. Setup requires three steps per device:

1. Install a shared group key (`writeGroupKey`)
2. Write the group key map (`writeGroupKeyMap`)
3. Add the device to the group (`node.groups(ep).addGroup(...)`)

After setup, multicast commands reach all members with the same latency
regardless of group size.

## Alternative: chip-tool subprocess

For teams that cannot build the Matter SDK, `example/chip_tool_bridge/`
demonstrates wrapping `chip-tool` in interactive mode as a subprocess.
This provides command invocation (no subscriptions) with ~5-50 ms latency.

## License

Apache 2.0 - see [LICENSE](LICENSE).
