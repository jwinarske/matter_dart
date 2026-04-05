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
  final client = await MatterClient.createWithMock(
    mock,
    storagePath: storagePath,
  );
  return (client, mock);
}
