import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/card.dart' as model;
import '../../models/room_state.dart';
import '../../models/table_state.dart';
import '../../network/api_client.dart';
import '../../network/live_game_client.dart';

class StartTableScreen extends StatefulWidget {
  const StartTableScreen({super.key});

  @override
  State<StartTableScreen> createState() => _StartTableScreenState();
}

class _StartTableScreenState extends State<StartTableScreen> {
  final _apiClient = ApiClient();
  bool _isCreating = false;

  Future<void> _createRoom() async {
    setState(() => _isCreating = true);

    try {
      final response = await _apiClient.createRoom();
      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TableDisplayScreen(
            initialRoom: RoomState.fromResponse(response),
            administratorId: response['administratorId']?.toString() ?? '',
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
              'Create a public table display.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'This device administers the room but does not occupy a seat. '
              'Everyone who wants to play joins through Player Mode.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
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
    required this.administratorId,
  });

  final RoomState initialRoom;
  final String administratorId;

  @override
  State<TableDisplayScreen> createState() => _TableDisplayScreenState();
}

class _TableDisplayScreenState extends State<TableDisplayScreen> {
  final _roomLiveClient = LiveGameClient();
  final _tableLiveClient = LiveGameClient();
  final _apiClient = ApiClient();
  StreamSubscription<RoomState>? _roomSubscription;
  StreamSubscription<TableState>? _tableSubscription;
  late RoomState _room;
  TableState? _table;
  String? _connectionError;
  String? _startError;
  bool _isStartingHand = false;

  @override
  void initState() {
    super.initState();
    _room = widget.initialRoom;
    _subscribeToRoom();
    _subscribeToTable();
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    _tableSubscription?.cancel();
    unawaited(_roomLiveClient.close());
    unawaited(_tableLiveClient.close());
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

  void _subscribeToTable() {
    _tableSubscription = _tableLiveClient.subscribeToTable(_room.code).listen(
      (table) {
        if (!mounted) {
          return;
        }
        setState(() {
          _table = table;
          _connectionError = null;
        });
      },
      onError: (Object error) {
        if (mounted) {
          setState(() => _connectionError = error.toString());
        }
      },
    );
  }

  Future<void> _startHand() async {
    setState(() {
      _isStartingHand = true;
      _startError = null;
    });
    try {
      await _apiClient.startHand(_room.code, widget.administratorId);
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
    final table = _table;
    if (table != null) {
      return _LiveTableScaffold(
        table: table,
        isStartingHand: _isStartingHand,
        startError: _startError,
        onStartNextHand: table.handComplete ? _startHand : null,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Table Administration')),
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

class _LiveTableScaffold extends StatelessWidget {
  const _LiveTableScaffold({
    required this.table,
    required this.isStartingHand,
    required this.startError,
    required this.onStartNextHand,
  });

  final TableState table;
  final bool isStartingHand;
  final String? startError;
  final VoidCallback? onStartNextHand;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Table ${table.roomCode}'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _TableMetric(label: 'Street', value: table.street.toUpperCase()),
                _TableMetric(label: 'Pot', value: '${table.pot}'),
                _TableMetric(label: 'Current bet', value: '${table.currentBet}'),
                _TableMetric(
                  label: 'Blinds',
                  value: '${table.smallBlind}/${table.bigBlind}',
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Community cards',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Center(
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ...table.communityCards.map((card) => _PublicCard(card: card)),
                  ...List.generate(
                    5 - table.communityCards.length,
                    (_) => const _EmptyCard(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            if (table.winnerSummary != null) ...[
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    table.winnerSummary!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            Text('Players', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...table.players.map(
              (player) => Card(
                color: player.acting
                    ? Theme.of(context).colorScheme.secondaryContainer
                    : null,
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(player.name.characters.first.toUpperCase()),
                  ),
                  title: Text(player.name),
                  subtitle: Text(
                    player.folded
                        ? 'Folded'
                        : '${player.chips} chips | Bet ${player.streetBet}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      if (player.id == table.dealerButtonPlayerId)
                        const Chip(label: Text('Dealer')),
                      if (player.acting) const Chip(label: Text('Acting')),
                    ],
                  ),
                ),
              ),
            ),
            if (table.handComplete) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: isStartingHand ? null : onStartNextHand,
                child: Text(isStartingHand ? 'Starting...' : 'Start Next Hand'),
              ),
            ],
            if (startError != null) ...[
              const SizedBox(height: 12),
              _ConnectionErrorBanner(message: startError!),
            ],
          ],
        ),
      ),
    );
  }
}

class _TableMetric extends StatelessWidget {
  const _TableMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        Text(value, style: Theme.of(context).textTheme.headlineSmall),
      ],
    );
  }
}

class _PublicCard extends StatelessWidget {
  const _PublicCard({required this.card});

  final model.Card card;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 94,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        '${card.rankSymbol}${card.suitSymbol}',
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: card.isRed ? Colors.red.shade700 : Colors.black87,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 94,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(9),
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
