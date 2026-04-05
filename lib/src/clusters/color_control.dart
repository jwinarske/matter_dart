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

// color_control.dart — Color Control cluster (0x0300) typed accessor.

import '../matter_cluster.dart';
import '../subscription.dart';

/// Color Control cluster accessor for a specific endpoint.
///
/// Supports hue/saturation, XY, and color temperature control modes.
class ColorControlCluster extends MatterCluster {
  static const clusterId = 0x0300;

  // Attributes
  static const _attrCurrentHue = 0x0000;
  static const _attrCurrentSaturation = 0x0001;
  static const _attrCurrentX = 0x0003;
  static const _attrCurrentY = 0x0004;
  static const _attrColorTemperatureMireds = 0x0007;
  static const _attrColorMode = 0x0008;

  // Commands
  static const _cmdMoveToHueAndSaturation = 0x06;
  static const _cmdMoveToColor = 0x07;
  static const _cmdMoveToColorTemperature = 0x0A;

  ColorControlCluster(super.clientHandle, super.nodeId, super.endpointId);

  /// Read current hue (0–254).
  Future<int> readCurrentHue() async {
    throw UnimplementedError('readCurrentHue requires bridge connection');
  }

  /// Read current saturation (0–254).
  Future<int> readCurrentSaturation() async {
    throw UnimplementedError(
        'readCurrentSaturation requires bridge connection');
  }

  /// Read current color temperature in mireds.
  Future<int> readColorTemperatureMireds() async {
    throw UnimplementedError(
        'readColorTemperatureMireds requires bridge connection');
  }

  /// Move to a specific hue and saturation.
  /// [hue] 0–254, [saturation] 0–254, [transitionTime] in 1/10th seconds.
  Future<void> moveToHueAndSaturation({
    required int hue,
    required int saturation,
    int transitionTime = 0,
  }) async {
    if (hue < 0 || hue > 254) {
      throw ArgumentError.value(hue, 'hue', 'Must be 0–254');
    }
    if (saturation < 0 || saturation > 254) {
      throw ArgumentError.value(saturation, 'saturation', 'Must be 0–254');
    }
    throw UnimplementedError(
        'moveToHueAndSaturation requires bridge connection');
  }

  /// Move to a specific CIE XY color.
  /// [colorX] and [colorY] are 0–65279 (CIE 1931 scaled by 65536).
  Future<void> moveToColor({
    required int colorX,
    required int colorY,
    int transitionTime = 0,
  }) async {
    throw UnimplementedError('moveToColor requires bridge connection');
  }

  /// Move to a specific color temperature.
  /// [colorTemperatureMireds] is in mireds (1,000,000 / Kelvin).
  /// Typical range: 153 (6500K) to 500 (2000K).
  Future<void> moveToColorTemperature({
    required int colorTemperatureMireds,
    int transitionTime = 0,
  }) async {
    throw UnimplementedError(
        'moveToColorTemperature requires bridge connection');
  }

  /// Subscribe to color temperature changes.
  Future<MatterSubscription> subscribeColorTemperature({
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError(
        'subscribeColorTemperature requires bridge connection');
  }
}

/// Color Control cluster operations on a Matter group.
class GroupColorControl {
  final dynamic _group;
  static const _clusterId = 0x0300;
  static const _cmdMoveToHueAndSaturation = 0x06;
  static const _cmdMoveToColorTemperature = 0x0A;

  GroupColorControl(this._group);

  Future<void> moveToHueAndSaturation({
    required int endpoint,
    required int hue,
    required int saturation,
    int transitionTime = 0,
  }) => _group.invokeCommand(
      endpoint: endpoint,
      clusterId: _clusterId,
      commandId: _cmdMoveToHueAndSaturation,
      fields: {
        'Hue': hue,
        'Saturation': saturation,
        'TransitionTime': transitionTime,
      });

  Future<void> moveToColorTemperature({
    required int endpoint,
    required int colorTemperatureMireds,
    int transitionTime = 0,
  }) => _group.invokeCommand(
      endpoint: endpoint,
      clusterId: _clusterId,
      commandId: _cmdMoveToColorTemperature,
      fields: {
        'ColorTemperatureMireds': colorTemperatureMireds,
        'TransitionTime': transitionTime,
      });
}
