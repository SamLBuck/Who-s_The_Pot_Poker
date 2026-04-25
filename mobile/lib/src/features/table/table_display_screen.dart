import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/room_state.dart';
import '../../network/api_client.dart';
import '../../network/live_game_client.dart';

class StartTableScreen extends StatefulWidget {
  const StartTableScreen({super.key});

  @override
  State<StartTableScreen> createState() => _StartTableScreenState();
}

class _StartTableScreenState extends State<StartTableScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hostNameController = TextEditingController(text: 'Host');
  final _apiClient = ApiClient();
  bool _isCreating = false;

  @override
  void dispose() {
    _hostNameController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isCreating = true);
    final hostName = _hostNameController.text.trim();

    try {
      final response = await _apiClient.createRoom(hostName);
      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TableDisplayScreen(
            initialRoom: RoomState.fromResponse(response),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create room: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Start Table')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Create a room for the table display.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Share the room code or QR placeholder with players once the room is ready.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _hostNameController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Host display name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a host name';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _isCreating ? null : _createRoom(),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isCreating ? null : _createRoom,
              child: Text(_isCreating ? 'Creating...' : 'Create Room'),
            ),
          ],
        ),
      ),
    );
  }
}

class TableDisplayScreen extends StatefulWidget {
  const TableDisplayScreen({
    super.key,
    required this.initialRoom,
  });

  final RoomState initialRoom;

  @override
  State<TableDisplayScreen> createState() => _TableDisplayScreenState();
}

class _TableDisplayScreenState extends State<TableDisplayScreen> {
  final _liveGameClient = LiveGameClient();
  final _apiClient = ApiClient();
  StreamSubscription<RoomState>? _roomSubscription;
  late RoomState _room;
  String? _connectionError;
  String? _startError;
  bool _isStartingHand = false;

  @override
  void initState() {
    super.initState();
    _room = widget.initialRoom;
    _subscribeToRoom();
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    unawaited(_liveGameClient.close());
    super.dispose();
  }

  void _subscribeToRoom() {
    _roomSubscription = _liveGameClient.subscribeToRoom(_room.code).listen(
      (room) {
        if (!mounted) {
          return;
        }
        setState(() {
          _room = room;
          _connectionError = null;
        });
      },
      onError: (Object error) {
        if (!mounted) {
          return;
        }
        setState(() => _connectionError = error.toString());
      },
      onDone: () {
        if (!mounted || _connectionError != null) {
          return;
        }
        setState(() => _connectionError = 'Disconnected from room updates.');
      },
    );
  }

  Future<void> _startHand() async {
    setState(() {
      _isStartingHand = true;
      _startError = null;
    });
    try {
      await _apiClient.startHand(_room.code);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _startError = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isStartingHand = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Table Waiting Room')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Room Code',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            SelectableText(
              _room.code,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
            ),
            const SizedBox(height: 24),
            Container(
              height: 180,
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text('QR code placeholder'),
              ),
            ),
            const SizedBox(height: 28),
            if (_connectionError != null) ...[
              _ConnectionErrorBanner(message: _connectionError!),
              const SizedBox(height: 16),
            ],
            _PlayersSection(players: _room.players),
            const SizedBox(height: 24),
            if (_startError != null) ...[
              _ConnectionErrorBanner(message: _startError!),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: (_room.players.length >= 2 && !_isStartingHand)
                  ? _startHand
                  : null,
              child: Text(
                _isStartingHand
                    ? 'Starting...'
                    : _room.players.length < 2
                        ? 'Waiting for players (need 2+)'
                        : 'Start Game',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionErrorBanner extends StatelessWidget {
  const _ConnectionErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          message,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
        ),
      ),
    );
  }
}

class _PlayersSection extends StatelessWidget {
  const _PlayersSection({required this.players});

  final List<PlayerPreview> players;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Joined Players',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (players.isEmpty)
          const Text('No players have joined yet.')
        else
          ...players.map((player) => _PlayerTile(player: player)),
      ],
    );
  }
}

class _PlayerTile extends StatelessWidget {
  const _PlayerTile({required this.player});

  final PlayerPreview player;

  @override
  Widget build(BuildContext context) {
    final chips = player.chips;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(player.name.characters.first.toUpperCase()),
        ),
        title: Text(player.name),
        subtitle: chips == null ? null : Text('$chips chips'),
      ),
    );
  }
}
