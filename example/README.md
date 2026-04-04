# matter_dart examples

## CLI examples

| Example | Description |
|---------|-------------|
| `commission_device.dart` | Commission a device via QR or manual code |
| `read_attribute.dart` | Read OnOff and Level attributes |
| `subscribe.dart` | Subscribe to OnOff state changes |
| `groups/setup_group.dart` | Full group key + membership setup |
| `groups/group_command.dart` | Multicast OnOff and Level commands |
| `groups/group_scene.dart` | Scene-like multicast sequences |
| `chip_tool_bridge/chip_tool_example.dart` | chip-tool subprocess wrapper |

## Flutter app

The `flutter_matter_app/` directory contains a complete Flutter app with:

- Device list with commissioning
- Per-device OnOff and Level control
- Group multicast control panel

```bash
cd flutter_matter_app
flutter run -d linux
```
