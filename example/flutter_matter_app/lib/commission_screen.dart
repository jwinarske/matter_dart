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

/// Commissioning screen for adding new Matter devices.
class CommissionScreen extends StatefulWidget {
  final MatterClient client;

  const CommissionScreen({super.key, required this.client});

  @override
  State<CommissionScreen> createState() => _CommissionScreenState();
}

class _CommissionScreenState extends State<CommissionScreen> {
  final _payloadController = TextEditingController();
  final _stages = <String>[];
  bool _commissioning = false;
  String? _error;
  MatterNode? _result;

  @override
  void dispose() {
    _payloadController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Commission Device')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _payloadController,
              decoration: const InputDecoration(
                labelText: 'Setup Payload',
                hintText: 'MT:-24J0AFN00KA0648G00 or 34970112332',
                border: OutlineInputBorder(),
              ),
              enabled: !_commissioning,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _commissioning ? null : _startCommission,
              child: _commissioning
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Commission'),
            ),
            const SizedBox(height: 16),

            // ── Progress ────────────────────────────────────────────────
            if (_stages.isNotEmpty) ...[
              Text('Progress:', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              ...List.generate(
                _stages.length,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Text(_stages[i]),
                    ],
                  ),
                ),
              ),
            ],

            // ── Result ──────────────────────────────────────────────────
            if (_result != null)
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Commissioned node '
                    '0x${_result!.nodeId.toRadixString(16).toUpperCase()}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),

            // ── Error ───────────────────────────────────────────────────
            if (_error != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _startCommission() async {
    final payload = _payloadController.text.trim();
    if (payload.isEmpty) return;

    setState(() {
      _commissioning = true;
      _stages.clear();
      _error = null;
      _result = null;
    });

    try {
      final node = await widget.client.commission(
        nodeId: DateTime.now().millisecondsSinceEpoch & 0xFFFF,
        setupPayload: payload,
        onStage: (stage) {
          setState(() => _stages.add(stage.stageName));
        },
      );
      setState(() => _result = node);
    } on MatterCommissionException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _commissioning = false);
    }
  }
}
