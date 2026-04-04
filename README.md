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

- Linux (Ubuntu 24.04) or macOS
- Dart SDK >= 3.10.0
- Python 3.10+, git, ninja-build
- clang++ 14 or later

### First build

The build hook downloads and builds the Matter SDK automatically on first use.
This takes 15-45 minutes and requires ~8 GB of disk space.

To use a pre-built SDK instead:

```bash
export MATTER_SDK_PATH=/path/to/connectedhomeip
export MATTER_BUILD_DIR=/path/to/connectedhomeip/out/controller_lib
export MATTER_SKIP_BUILD=1
```

### Running examples

```bash
dart run example/commission_device.dart 'MT:-24J0AFN00KA0648G00'
dart run example/subscribe.dart
dart run example/groups/setup_group.dart
dart run example/groups/group_command.dart
```

### Flutter example app

```bash
cd example/flutter_matter_app
flutter run -d linux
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
