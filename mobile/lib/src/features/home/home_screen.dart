import 'package:flutter/material.dart';

import '../../network/connection_service.dart';
import '../connection/connection_setup_screen.dart';
import '../player/player_controller_screen.dart';
import '../table/table_display_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.connectionSession});

  final ConnectionSession connectionSession;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Who's the Pot"),
        actions: [
          IconButton(
            tooltip: 'Connection settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ConnectionSetupScreen(
                    connectionSession: connectionSession,
                    allowBack: true,
                    onConnected: () => Navigator.of(context).pop(),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.settings_ethernet),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Poker for the room.',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text('Start a private table or join with a room code.'),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StartTableScreen(
                        connectionSession: connectionSession,
                      ),
                    ),
                  );
                },
                child: const Text('Start Table'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => JoinTableScreen(
                        connectionSession: connectionSession,
                      ),
                    ),
                  );
                },
                child: const Text('Join Table'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
