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

import 'commission_screen.dart';
import 'device_screen.dart';
import 'group_screen.dart';

/// Home screen showing the device list and fabric status.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  MatterClient? _client;
  String _status = 'Not connected';
  final _nodes = <MatterNode>[];

  @override
  void initState() {
    super.initState();
    _initClient();
  }

  Future<void> _initClient() async {
    try {
      final client = await MatterClient.create(
        storagePath: '/tmp/matter_dart_app',
      );
      _attachClient(client);
    } on MatterInitException {
      // Native bridge not available — fall back to mock for demo
      await _initMockClient();
    }
  }

  Future<void> _initMockClient() async {
    final mock = _DemoMatterBridge();
    final client = await MatterClient.createWithMock(
      mock,
      storagePath: ':memory:',
    );
    _attachClient(client);
    setState(() => _status = 'Demo mode (no Matter SDK)');
  }

  void _attachClient(MatterClient client) {
    client.nodeAdded.listen((node) {
      setState(() => _nodes.add(node));
    });
    client.nodeRemoved.listen((node) {
      setState(() => _nodes.removeWhere((n) => n.nodeId == node.nodeId));
    });
    setState(() {
      _client = client;
      _status = _status == 'Not connected' ? 'Connected' : _status;
      _nodes.addAll(client.nodes);
    });
  }

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Matter Controller'),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_work),
            tooltip: 'Groups',
            onPressed: _client == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => GroupScreen(client: _client!),
                    ),
                  ),
          ),
        ],
      ),
      body: _nodes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_status, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  if (_client != null)
                    const Text('No devices commissioned yet.'),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _nodes.length,
              itemBuilder: (context, index) {
                final node = _nodes[index];
                return ListTile(
                  leading: const Icon(Icons.devices),
                  title: Text(
                    'Node 0x${node.nodeId.toRadixString(16).toUpperCase()}',
                  ),
                  subtitle: Text(
                    node.info.deviceName.isNotEmpty
                        ? node.info.deviceName
                        : 'Matter device',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          DeviceScreen(client: _client!, node: node),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: _client == null
          ? null
          : FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CommissionScreen(client: _client!),
                ),
              ),
              child: const Icon(Icons.add),
            ),
    );
  }
}

/// Minimal mock bridge for demo mode when the Matter SDK is not built.
class _DemoMatterBridge implements MatterBridgeAbi {
  @override
  Object? controllerCreate(int eventsPort, String storagePath) => Object();
  @override
  void controllerDestroy(Object handle) {}
  @override
  void commission(Object handle, int nodeId, String payload, int resultPort) {}
  @override
  void unpair(Object handle, int nodeId, int resultPort) {}
  @override
  void readAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int resultPort,
  ) {}
  @override
  void writeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    dynamic tlvBuf,
    int resultPort,
  ) {}
  @override
  void invokeCommand(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int commandId,
    dynamic fieldsJson,
    int resultPort,
  ) {}
  @override
  Object? subscribeAttribute(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int attributeId,
    int minInterval,
    int maxInterval,
    int reportsPort,
  ) => null;
  @override
  void subscriptionShutdown(Object subHandle) {}
  @override
  Object? subscribeEvent(
    Object handle,
    int nodeId,
    int endpointId,
    int clusterId,
    int eventId,
    int minInterval,
    int maxInterval,
    int eventsPort,
  ) => null;
  @override
  void groupsAddGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    String groupName,
    int resultPort,
  ) {}
  @override
  void groupsRemoveGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {}
  @override
  void groupsViewGroup(
    Object handle,
    int nodeId,
    int endpointId,
    int groupId,
    int resultPort,
  ) {}
  @override
  void groupsGetMembership(
    Object handle,
    int nodeId,
    int endpointId,
    int resultPort,
  ) {}
  @override
  void groupKeySetWrite(
    Object handle,
    int nodeId,
    int endpointId,
    dynamic keySetJson,
    int resultPort,
  ) {}
  @override
  void groupKeyMapWrite(
    Object handle,
    int nodeId,
    int endpointId,
    dynamic mapJson,
    int resultPort,
  ) {}
  @override
  void groupInvokeCommand(
    Object handle,
    int groupId,
    int endpointId,
    int clusterId,
    int commandId,
    dynamic fieldsJson,
    int resultPort,
  ) {}
}
