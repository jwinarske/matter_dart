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
          storagePath: '/tmp/matter_dart_app');
      client.nodeAdded.listen((node) {
        setState(() => _nodes.add(node));
      });
      client.nodeRemoved.listen((node) {
        setState(() => _nodes.removeWhere((n) => n.nodeId == node.nodeId));
      });
      setState(() {
        _client = client;
        _status = 'Connected';
        _nodes.addAll(client.nodes);
      });
    } on MatterInitException catch (e) {
      setState(() => _status = 'Init failed: ${e.message}');
    }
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
                        builder: (_) => GroupScreen(client: _client!))),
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
                      'Node 0x${node.nodeId.toRadixString(16).toUpperCase()}'),
                  subtitle: Text(node.info.deviceName.isNotEmpty
                      ? node.info.deviceName
                      : 'Matter device'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) =>
                            DeviceScreen(client: _client!, node: node)),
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
                    builder: (_) => CommissionScreen(client: _client!)),
              ),
              child: const Icon(Icons.add),
            ),
    );
  }
}
