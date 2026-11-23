import 'package:flutter/material.dart';

import '../../models/connection_profile.dart';
import '../../network/connection_service.dart';

class ConnectionSetupScreen extends StatefulWidget {
  const ConnectionSetupScreen({
    super.key,
    required this.connectionSession,
    required this.onConnected,
    this.allowBack = false,
  });

  final ConnectionSession connectionSession;
  final VoidCallback onConnected;
  final bool allowBack;

  @override
  State<ConnectionSetupScreen> createState() => _ConnectionSetupScreenState();
}

class _ConnectionSetupScreenState extends State<ConnectionSetupScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.connectionSession.currentProfile?.origin ?? '',
  );
  ConnectionDiagnostic? _diagnostic;
  bool _testing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _testAndSave() async {
    setState(() {
      _testing = true;
      _diagnostic = null;
    });
    final result = await widget.connectionSession.testAndSave(_controller.text);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _diagnostic = result;
    });
    if (result.isConnected) {
      widget.onConnected();
    }
  }

  Future<void> _reset() async {
    await widget.connectionSession.reset();
    if (!mounted) return;
    _controller.clear();
    setState(() => _diagnostic = null);
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.connectionSession.currentProfile;
    final loopback = ConnectionProfile.inputUsesLoopback(_controller.text);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backend connection'),
        automaticallyImplyLeading: widget.allowBack,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Connect to the game server',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter the backend computer’s local-network address, including https:// (or http:// for local debug testing) and the port.',
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('backend-origin-field'),
              controller: _controller,
              enabled: !_testing,
              keyboardType: TextInputType.url,
              autocorrect: false,
              onChanged: (_) => setState(() => _diagnostic = null),
              decoration: const InputDecoration(
                labelText: 'Backend address',
                hintText: 'http://192.168.1.50:8081',
                border: OutlineInputBorder(),
              ),
            ),
            if (loopback) ...[
              const SizedBox(height: 12),
              const Text(
                'Loopback points to this physical device. Use the backend computer’s LAN address.',
                key: Key('loopback-guidance'),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('test-connection-button'),
              onPressed: _testing ? null : _testAndSave,
              icon: _testing
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lan),
              label: Text(_testing
                  ? 'Testing...'
                  : _diagnostic?.retryAllowed == true
                      ? 'Retry connection'
                      : 'Test and save'),
            ),
            if (profile != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('reset-connection-button'),
                onPressed: _testing ? null : _reset,
                child: const Text('Reset saved address'),
              ),
            ],
            if (_diagnostic != null) ...[
              const SizedBox(height: 16),
              _DiagnosticCard(diagnostic: _diagnostic!),
            ],
          ],
        ),
      ),
    );
  }
}

class _DiagnosticCard extends StatelessWidget {
  const _DiagnosticCard({required this.diagnostic});
  final ConnectionDiagnostic diagnostic;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      key: const Key('connection-diagnostic'),
      color: diagnostic.isConnected
          ? colors.primaryContainer
          : colors.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(diagnostic.message),
      ),
    );
  }
}
