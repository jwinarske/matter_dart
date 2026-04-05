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
