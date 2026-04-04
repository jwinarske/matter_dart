## 0.1.0

- Initial release of matter_dart controller bridge.
- Commission devices via QR code or manual pairing code.
- Read/write attributes on any cluster and endpoint.
- Subscribe to attribute and event reports with zero-copy delivery.
- Group multicast commands via IPv6 multicast.
- Typed cluster accessors: OnOff, LevelControl, ColorControl,
  DoorLock, Thermostat, WindowCovering, BasicInformation, Groups.
- TLV encoder/decoder for all Matter primitive and container types.
- GroupKeyManagement support for shared key provisioning.
- Dart build hook for automatic Matter SDK clone, build, and bridge
  compilation.
- Flutter example app with device list, commissioning, and group control.
- chip-tool subprocess bridge example for SDK-free usage.
