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

// Scenes + Groups combined example.
//
// Demonstrates using group commands with multiple cluster types:
// OnOff, LevelControl, and ColorControl in a single scene-like sequence.
//
// Requires group setup from example/groups/setup_group.dart.

// ignore_for_file: avoid_print

import 'package:matter_dart/matter_dart.dart';

const _groupId = 0x0001;
const _endpoint = 1;

Future<void> main() async {
  final client = await MatterClient.create(storagePath: '/tmp/matter_dart');
  final group = client.group(groupId: _groupId);

  // ── "Movie mode" scene: dim warm lights ─────────────────────────────────
  print('Setting movie mode...');
  await group.onOff.on(endpoint: _endpoint);
  await group.levelControl.moveToLevel(
    endpoint: _endpoint,
    level: 50,
    transitionTime: 20,
  );
  // Color temperature would use GroupColorControl when connected:
  // await group.colorControl.moveToColorTemperature(
  //     endpoint: _endpoint, colorTemperatureMireds: 400, transitionTime: 20);

  await Future<void>.delayed(const Duration(seconds: 5));

  // ── "Bright mode" scene: full brightness cool white ─────────────────────
  print('Setting bright mode...');
  await group.levelControl.moveToLevel(
    endpoint: _endpoint,
    level: 254,
    transitionTime: 10,
  );
  // await group.colorControl.moveToColorTemperature(
  //     endpoint: _endpoint, colorTemperatureMireds: 200, transitionTime: 10);

  await Future<void>.delayed(const Duration(seconds: 5));

  // ── All off ─────────────────────────────────────────────────────────────
  print('Turning all off...');
  await group.onOff.off(endpoint: _endpoint);

  await client.close();
}
