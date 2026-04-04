// mock_controller.dart — Test helper for creating a MatterClient with mock.

import 'package:matter_dart/matter_dart.dart';
import 'mock_matter_bridge.dart';

/// Creates a MatterClient backed by a TestMatterBridge for unit testing.
///
/// The mock bridge records all calls and can be configured to simulate
/// errors or specific responses.
Future<(MatterClient, TestMatterBridge)> createTestClient({
  String storagePath = ':memory:',
}) async {
  final mock = TestMatterBridge();
  final client = await MatterClient.createWithMock(mock,
      storagePath: storagePath);
  return (client, mock);
}
