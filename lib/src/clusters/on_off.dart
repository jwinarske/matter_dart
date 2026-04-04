// on_off.dart — OnOff cluster (0x0006) typed accessor.

import '../matter_attribute.dart';
import '../matter_cluster.dart';
import '../subscription.dart';

/// OnOff cluster accessor for a specific endpoint.
class OnOffCluster extends MatterCluster {
  static const clusterId = 0x0006;
  static const _attrOnOff = 0x0000;
  static const _attrGlobalSceneControl = 0x4000;
  static const _attrOnTime = 0x4001;
  static const _attrOffWaitTime = 0x4002;

  static const _cmdOff = 0x00;
  static const _cmdOn = 0x01;
  static const _cmdToggle = 0x02;

  OnOffCluster(super.clientHandle, super.nodeId, super.endpointId);

  /// Read the current OnOff state.
  Future<bool> readOnOff() async {
    // Delegates to MatterNode.readAttribute — full impl connects in PR 5
    throw UnimplementedError('readOnOff requires bridge connection');
  }

  /// Send the On command.
  Future<void> on() async {
    throw UnimplementedError('on requires bridge connection');
  }

  /// Send the Off command.
  Future<void> off() async {
    throw UnimplementedError('off requires bridge connection');
  }

  /// Send the Toggle command.
  Future<void> toggle() async {
    throw UnimplementedError('toggle requires bridge connection');
  }

  /// Subscribe to OnOff state changes.
  Future<MatterSubscription> subscribeOnOff({
    int minIntervalSeconds = 0,
    int maxIntervalSeconds = 60,
  }) async {
    throw UnimplementedError('subscribeOnOff requires bridge connection');
  }
}
