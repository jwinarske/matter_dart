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

/// Per-device control screen showing cluster controls.
class DeviceScreen extends StatefulWidget {
  final MatterClient client;
  final MatterNode node;

  const DeviceScreen({super.key, required this.client, required this.node});

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  bool _onOff = false;
  int _level = 128;
  String _error = '';

  @override
  Widget build(BuildContext context) {
    final nodeHex = '0x${widget.node.nodeId.toRadixString(16).toUpperCase()}';

    return Scaffold(
      appBar: AppBar(title: Text('Device $nodeHex')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Device info ──────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Node ID: $nodeHex',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (widget.node.info.deviceName.isNotEmpty)
                    Text('Name: ${widget.node.info.deviceName}'),
                  if (widget.node.info.vendorId != 0)
                    Text(
                      'Vendor: 0x${widget.node.info.vendorId.toRadixString(16)}',
                    ),
                  if (widget.node.info.productId != 0)
                    Text(
                      'Product: 0x${widget.node.info.productId.toRadixString(16)}',
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── OnOff control ────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OnOff Cluster',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    title: const Text('Power'),
                    value: _onOff,
                    onChanged: (value) => setState(() => _onOff = value),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FilledButton(
                        onPressed: () => _readOnOff(),
                        child: const Text('Read'),
                      ),
                      FilledButton(
                        onPressed: () => _toggleOnOff(),
                        child: const Text('Toggle'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Level control ────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Level Control',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _level.toDouble(),
                    min: 0,
                    max: 254,
                    divisions: 254,
                    label: '$_level',
                    onChanged: (v) => setState(() => _level = v.round()),
                  ),
                  Center(
                    child: FilledButton(
                      onPressed: () => _setLevel(),
                      child: Text('Set Level: $_level'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_error.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _readOnOff() async {
    try {
      final report = await widget.node.readAttribute(
        endpointId: 1,
        clusterId: 0x0006,
        attributeId: 0x0000,
      );
      setState(() {
        _onOff = report.value as bool? ?? false;
        _error = '';
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _toggleOnOff() async {
    try {
      // Toggle would invoke command 0x02 on OnOff cluster
      setState(() {
        _onOff = !_onOff;
        _error = '';
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _setLevel() async {
    try {
      await widget.node.writeAttribute(
        endpointId: 1,
        clusterId: 0x0008,
        attributeId: 0x0000,
        value: _level,
      );
      setState(() => _error = '');
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }
}
