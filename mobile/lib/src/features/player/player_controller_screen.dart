import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/card.dart' as model;
import '../../models/private_player_state.dart';
import '../../models/room_state.dart';
import '../../network/api_client.dart';
import '../../network/live_game_client.dart';

class JoinTableScreen extends StatefulWidget {
  const JoinTableScreen({super.key});

  @override
  State<JoinTableScreen> createState() => _JoinTableScreenState();
}

class _JoinTableScreenState extends State<JoinTableScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roomCodeController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _apiClient = ApiClient();
  bool _isJoining = false;

  @override
  void dispose() {
    _roomCodeController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _joinRoom() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isJoining = true);
    final roomCode = _roomCodeController.text.trim().toUpperCase();
    final displayName = _displayNameController.text.trim();

    try {
      final response = await _apiClient.joinRoom(roomCode, displayName);
      if (!mounted) {
        return;
      }

      final playerId = response['playerId']?.toString() ?? '';

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PlayerControllerScreen(
            initialRoom: RoomState.fromResponse(response),
            playerName: displayName,
            playerId: playerId,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not join room: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join Table')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Join a room from the table display.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the room code and the name other players should see.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _roomCodeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Room code',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a room code';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _displayNameController,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Display name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a display name';
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) => _isJoining ? null : _joinRoom(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isJoining ? null : _joinRoom,
              child: Text(_isJoining ? 'Joining...' : 'Join Room'),
            ),
          ],
        ),
      ),
    );
  }
}

class PlayerControllerScreen extends StatefulWidget {
  const PlayerControllerScreen({
    super.key,
    required this.initialRoom,
    required this.playerName,
    required this.playerId,
  });

  final RoomState initialRoom;
  final String playerName;
  final String playerId;

  @override
  State<PlayerControllerScreen> createState() => _PlayerControllerScreenState();
}

class _PlayerControllerScreenState extends State<PlayerControllerScreen> {
  final _roomLiveClient = LiveGameClient();
  final _playerLiveClient = LiveGameClient();
  final _apiClient = ApiClient();
  StreamSubscription<RoomState>? _roomSubscription;
  StreamSubscription<PrivatePlayerState>? _playerSubscription;
  late RoomState _room;
  PrivatePlayerState? _privateState;
  String? _connectionError;
  String? _actionError;
  bool _isActing = false;

  @override
  void initState() {
    super.initState();
    _room = widget.initialRoom;
    _subscribeToRoom();
    if (widget.playerId.isNotEmpty) {
      _subscribeToPlayer();
    }
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    _playerSubscription?.cancel();
    unawaited(_roomLiveClient.close());
    unawaited(_playerLiveClient.close());
    super.dispose();
  }

  void _subscribeToRoom() {
    _roomSubscription = _roomLiveClient.subscribeToRoom(_room.code).listen(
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

  void _subscribeToPlayer() {
    _playerSubscription =
        _playerLiveClient.subscribeToPlayer(_room.code, widget.playerId).listen(
      (state) {
        if (!mounted) {
          return;
        }
        setState(() => _privateState = state);
      },
      onError: (Object error) {
        if (!mounted) {
          return;
        }
        setState(() => _connectionError = error.toString());
      },
    );
  }

  Future<void> _act(String action, {int amount = 0}) async {
    setState(() {
      _isActing = true;
      _actionError = null;
    });
    try {
      await _apiClient.act(
        roomCode: _room.code,
        playerId: widget.playerId,
        action: action,
        amount: amount,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _actionError = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isActing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inHand = _privateState != null && !_privateState!.handComplete;
    return Scaffold(
      appBar: AppBar(
        title: Text(inHand ? 'Your Hand' : 'Player Waiting Room'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'You are in ${_room.code}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              inHand
                  ? 'Hello ${widget.playerName}.'
                  : 'Waiting for the host to start the table, ${widget.playerName}.',
            ),
            const SizedBox(height: 20),
            if (_connectionError != null) ...[
              _ConnectionErrorBanner(message: _connectionError!),
              const SizedBox(height: 16),
            ],
            if (_privateState != null) ...[
              _HoleCardsView(state: _privateState!),
              const SizedBox(height: 16),
              _ActionPanel(
                state: _privateState!,
                isActing: _isActing,
                onAction: _act,
              ),
              if (_actionError != null) ...[
                const SizedBox(height: 12),
                _ConnectionErrorBanner(message: _actionError!),
              ],
              const SizedBox(height: 24),
            ] else ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            Text(
              'Joined Players',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (_room.players.isEmpty)
              const Text('Waiting for the player list.')
            else
              ..._room.players.map((player) {
                final isCurrentPlayer = player.name == widget.playerName;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(player.name.characters.first.toUpperCase()),
                    ),
                    title: Text(player.name),
                    trailing: isCurrentPlayer ? const Text('You') : null,
                  ),
                );
              }),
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
