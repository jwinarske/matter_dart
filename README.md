# matter_dart

Dart controller bridge for the Matter smart home protocol.

Commissions devices, reads/writes attributes, subscribes to reports, and sends
group multicast commands. Built on the
[connectedhomeip](https://github.com/project-chip/connectedhomeip) C++ SDK via
Dart build hooks.

## Platforms

- Linux (x86_64, arm64)
- macOS (x86_64, arm64)

## Setup

### Prerequisites

- Linux (Ubuntu 24.04) or macOS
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

## License

Apache 2.0 — see [LICENSE](LICENSE).
