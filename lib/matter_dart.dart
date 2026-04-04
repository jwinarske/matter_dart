/// Dart controller bridge for the Matter smart home protocol.
///
/// Commissions devices, reads/writes attributes, subscribes to reports,
/// and sends group multicast commands via the connectedhomeip C++ SDK.
library matter_dart;

export 'src/matter_client.dart';
export 'src/matter_node.dart';
export 'src/matter_endpoint.dart';
export 'src/matter_cluster.dart';
export 'src/matter_attribute.dart';
export 'src/commissioning.dart';
export 'src/exceptions.dart';
export 'src/ffi/types.dart';
export 'src/subscription.dart';
export 'src/tlv.dart';
export 'src/clusters/on_off.dart';
export 'src/clusters/level_control.dart';
export 'src/clusters/basic_information.dart';
export 'src/clusters/color_control.dart';
export 'src/clusters/door_lock.dart';
export 'src/clusters/thermostat.dart';
export 'src/clusters/window_covering.dart';
export 'src/clusters/groups.dart';
export 'src/matter_group.dart';
