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

// thermostat.dart — Thermostat cluster (0x0201) typed accessor.

import '../matter_cluster.dart';
import '../subscription.dart';

/// Thermostat cluster accessor for a specific endpoint.
class ThermostatCluster extends MatterCluster {
  static const clusterId = 0x0201;

  // Attributes
  static const _attrLocalTemperature = 0x0000;
  static const _attrOccupiedCoolingSetpoint = 0x0011;
  static const _attrOccupiedHeatingSetpoint = 0x0012;
  static const _attrSystemMode = 0x001C;

  // Commands
  static const _cmdSetpointRaiseLower = 0x00;

  /// System mode values.
  static const systemModeOff = 0;
  static const systemModeAuto = 1;
  static const systemModeCool = 3;
  static const systemModeHeat = 4;

  ThermostatCluster(super.clientHandle, super.nodeId, super.endpointId);

  /// Read the local temperature in 0.01 °C units.
  /// Example: 2350 = 23.50 °C.
  Future<int> readLocalTemperature() async {
    throw UnimplementedError(
        'readLocalTemperature requires bridge connection');
  }

  /// Read the occupied cooling setpoint in 0.01 °C units.
  Future<int> readOccupiedCoolingSetpoint() async {
    throw UnimplementedError(
        'readOccupiedCoolingSetpoint requires bridge connection');
  }

  /// Read the occupied heating setpoint in 0.01 °C units.
  Future<int> readOccupiedHeatingSetpoint() async {
    throw UnimplementedError(
        'readOccupiedHeatingSetpoint requires bridge connection');
  }

  /// Read the current system mode.
  Future<int> readSystemMode() async {
    throw UnimplementedError('readSystemMode requires bridge connection');
  }

  /// Adjust the setpoint up or down.
  /// [mode]: 0=heat, 1=cool, 2=both.
  /// [amount] in 0.1 °C units (positive=raise, negative=lower).
  Future<void> setpointRaiseLower({
    required int mode,
    required int amount,
  }) async {
    throw UnimplementedError(
        'setpointRaiseLower requires bridge connection');
  }

  /// Subscribe to local temperature changes.
  Future<MatterSubscription> subscribeLocalTemperature({
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError(
        'subscribeLocalTemperature requires bridge connection');
  }
}

/// Thermostat cluster operations on a Matter group.
class GroupThermostat {
  final dynamic _group;
  static const _clusterId = 0x0201;
  static const _cmdSetpointRaiseLower = 0x00;

  GroupThermostat(this._group);

  /// Adjust setpoint for all thermostats in the group.
  Future<void> setpointRaiseLower({
    required int endpoint,
    required int mode,
    required int amount,
  }) => _group.invokeCommand(
      endpoint: endpoint,
      clusterId: _clusterId,
      commandId: _cmdSetpointRaiseLower,
      fields: {'Mode': mode, 'Amount': amount});
}
