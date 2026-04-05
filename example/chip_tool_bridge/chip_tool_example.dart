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

// Approach 2: Use chip-tool subprocess for teams that cannot build the SDK.
// Requires chip-tool on PATH, pre-commissioned node 0x1234.
//
// chip-tool interactive mode avoids per-command stack init overhead.
// This wrapper is significantly simpler than the native bridge but
// only supports command invocation (no subscriptions, no push reports).

// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';

class ChipToolBridge {
  late final Process _process;
  final _lines = StreamController<String>.broadcast();

  Future<void> start() async {
    _process = await Process.start(
      'chip-tool',
      ['interactive', 'start'],
      environment: {'CHIP_TOOL_STORAGE': '/tmp/chip_tool_store'},
    );
    _process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_lines.add);
  }

  /// Send a command and wait for the JSON result line.
  Future<Map<String, Object?>> invoke(String command) async {
    _process.stdin.writeln(command);
    // chip-tool emits a JSON object line per result in interactive mode
    await for (final line in _lines.stream) {
      if (line.startsWith('{') || line.startsWith('[')) {
        return json.decode(line) as Map<String, Object?>;
      }
    }
    throw Exception('No JSON response for: $command');
  }

  Future<void> close() async {
    _process.stdin.writeln('exit');
    await _process.exitCode;
  }
}

Future<void> main() async {
  final bridge = ChipToolBridge();
  await bridge.start();

  // Toggle a light on node 0x1234 endpoint 1
  final result = await bridge.invoke('onoff toggle 0x1234 1');
  print('OnOff toggle result: $result');

  // Read current level
  final level = await bridge.invoke('levelcontrol read current-level 0x1234 1');
  print('Current level: $level');

  await bridge.close();
}
