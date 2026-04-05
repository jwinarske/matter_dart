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

import 'package:flutter/material.dart';
import 'package:matter_dart/matter_dart.dart';

/// Group management and multicast command screen.
class GroupScreen extends StatefulWidget {
  final MatterClient client;

  const GroupScreen({super.key, required this.client});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  final _groupIdController = TextEditingController(text: '1');
  String _status = '';

  @override
  void dispose() {
    _groupIdController.dispose();
    super.dispose();
  }

  int get _groupId => int.tryParse(_groupIdController.text) ?? 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group Control')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Group selector ────────────────────────────────────────────
          TextField(
            controller: _groupIdController,
            decoration: const InputDecoration(
              labelText: 'Group ID',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 24),

          // ── OnOff commands ────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OnOff (Group)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FilledButton(
                        onPressed: () => _groupOnOff('on'),
                        child: const Text('All On'),
                      ),
                      FilledButton(
                        onPressed: () => _groupOnOff('off'),
                        child: const Text('All Off'),
                      ),
                      FilledButton(
                        onPressed: () => _groupOnOff('toggle'),
                        child: const Text('Toggle'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Level commands ────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Level Control (Group)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final level in [25, 50, 128, 200, 254])
                        FilledButton.tonal(
                          onPressed: () => _groupLevel(level),
                          child: Text('$level'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Group setup ──────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Group Setup',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'To set up a group, commission devices first, then '
                    'use the CLI examples:\n\n'
                    '  dart run example/groups/setup_group.dart\n'
                    '  dart run example/groups/group_command.dart',
                  ),
                ],
              ),
            ),
          ),

          if (_status.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(_status, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }

  Future<void> _groupOnOff(String action) async {
    try {
      final group = widget.client.group(groupId: _groupId);
      switch (action) {
        case 'on':
          await group.onOff.on(endpoint: 1);
        case 'off':
          await group.onOff.off(endpoint: 1);
        case 'toggle':
          await group.onOff.toggle(endpoint: 1);
      }
      setState(() => _status = 'Sent $action to group $_groupId');
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  Future<void> _groupLevel(int level) async {
    try {
      final group = widget.client.group(groupId: _groupId);
      await group.levelControl.moveToLevel(
        endpoint: 1,
        level: level,
        transitionTime: 10,
      );
      setState(() => _status = 'Sent level $level to group $_groupId');
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }
}
