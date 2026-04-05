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

@TestOn('vm')
library subscription_test;

import 'dart:typed_data';

import 'package:matter_dart/matter_dart.dart';
import 'package:test/test.dart';

void main() {
  group('MatterSubscription', () {
    test('isActive starts true', () {
      final sub = MatterSubscription(Object(), (_) {});
      expect(sub.isActive, isTrue);
    });

    test('shutdown sets isActive to false', () async {
      var shutdownCalled = false;
      final sub = MatterSubscription(Object(), (_) {
        shutdownCalled = true;
      });

      await sub.shutdown();
      expect(sub.isActive, isFalse);
      expect(shutdownCalled, isTrue);
    });

    test('shutdown is idempotent', () async {
      var callCount = 0;
      final sub = MatterSubscription(Object(), (_) {
        callCount++;
      });

      await sub.shutdown();
      await sub.shutdown();
      expect(callCount, equals(1));
    });

    test('handleMessage with SubscriptionTerminated closes stream', () async {
      final sub = MatterSubscription(Object(), (_) {});

      // Post a SubscriptionTerminated message
      final msg = Uint8List.fromList([
        WireDiscriminator.subscriptionTerminated,
      ]);
      sub.handleMessage(msg);

      expect(sub.isActive, isFalse);
    });
  });

  group('MatterEventSubscription', () {
    test('isActive starts true', () {
      final sub = MatterEventSubscription(Object(), (_) {});
      expect(sub.isActive, isTrue);
    });

    test('shutdown sets isActive to false', () async {
      final sub = MatterEventSubscription(Object(), (_) {});
      await sub.shutdown();
      expect(sub.isActive, isFalse);
    });
  });

  group('EventReport', () {
    test('stores all fields', () {
      const report = EventReport(
        nodeId: 0x1234,
        endpointId: 1,
        clusterId: 0x0040,
        eventId: 0x0000,
        eventNumber: 42,
        priority: 1,
        timestampMs: 1000,
        value: null,
      );

      expect(report.nodeId, equals(0x1234));
      expect(report.eventId, equals(0x0000));
      expect(report.priority, equals(1));
    });
  });
}
