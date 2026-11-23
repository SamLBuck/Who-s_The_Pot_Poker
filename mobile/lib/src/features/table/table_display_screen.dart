import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/card.dart' as model;
import '../../models/room_state.dart';
import '../../models/table_state.dart';
import '../../network/api_client.dart';
import '../../network/connection_service.dart';
import '../../network/live_game_client.dart';
import '../connection/disconnected_banner.dart';

class StartTableScreen extends StatefulWidget {
  const StartTableScreen({super.key, required this.connectionSession});

  final ConnectionSession connectionSession;

  @override
  State<StartTableScreen> createState() => _StartTableScreenState();
}

class _StartTableScreenState extends State<StartTableScreen> {
  late final _apiClient = widget.connectionSession.createApiClient();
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
            connectionSession: widget.connectionSession,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Could not create room. Check your connection and retry.')),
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
    this.roomUpdates,
    this.tableUpdates,
    this.apiClient,
    this.connectionSession,
  });

  final RoomState initialRoom;
  final String administratorId;
  final Stream<RoomState>? roomUpdates;
  final Stream<TableState>? tableUpdates;
  final ApiClient? apiClient;
  final ConnectionSession? connectionSession;

  @override
  State<TableDisplayScreen> createState() => _TableDisplayScreenState();
}

class _TableDisplayScreenState extends State<TableDisplayScreen> {
  late final LiveGameClient? _roomLiveClient = widget.roomUpdates == null
      ? widget.connectionSession!.createLiveGameClient()
      : null;
  late final LiveGameClient? _tableLiveClient = widget.tableUpdates == null
      ? widget.connectionSession!.createLiveGameClient()
      : null;
  late final ApiClient _apiClient =
      widget.apiClient ?? widget.connectionSession!.createApiClient();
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
    if (_roomLiveClient != null) unawaited(_roomLiveClient.close());
    if (_tableLiveClient != null) unawaited(_tableLiveClient.close());
    super.dispose();
  }

  void _subscribeToRoom() {
    _roomSubscription =
        (widget.roomUpdates ?? _roomLiveClient!.subscribeToRoom(_room.code))
            .listen(
      (room) {
        if (!mounted) {
          return;
        }
        setState(() {
          _room = room;
        });
      },
      onError: (Object error) {
        if (!mounted) {
          return;
        }
        setState(() => _connectionError =
            'Disconnected. Showing the last received state.');
      },
      onDone: () {
        if (!mounted || _connectionError != null) {
          return;
        }
        setState(() => _connectionError =
            'Disconnected. Showing the last received state.');
      },
    );
  }

  void _subscribeToTable() {
    _tableSubscription =
        (widget.tableUpdates ?? _tableLiveClient!.subscribeToTable(_room.code))
            .listen(
      (table) {
        if (!mounted) {
          return;
        }
        setState(() {
          _table = table;
        });
      },
      onError: (Object error) {
        if (mounted) {
          setState(() => _connectionError =
              'Disconnected. Showing the last received state.');
        }
      },
      onDone: () {
        if (mounted) {
          setState(() => _connectionError =
              'Disconnected. Showing the last received state.');
        }
      },
    );
  }

  Future<void> _startHand() async {
    if (_connectionError != null) return;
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
      setState(() => _startError =
          'Could not start the hand. Check the connection and player count.');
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
        onStartNextHand:
            table.handComplete && _connectionError == null ? _startHand : null,
        disconnected: _connectionError != null,
        connectionSession: widget.connectionSession,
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
            const Text(
              'On each player device, choose Join Table and enter this room code. '
              'Keep this screen open as the shared table.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            if (_connectionError != null) ...[
              DisconnectedBanner(connectionSession: widget.connectionSession),
              const SizedBox(height: 16),
            ],
            _PlayersSection(players: _room.players),
            const SizedBox(height: 24),
            if (_startError != null) ...[
              _ConnectionErrorBanner(message: _startError!),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: (_room.players.length >= 2 &&
                      !_isStartingHand &&
                      _connectionError == null)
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
    required this.disconnected,
    this.connectionSession,
  });

  final TableState table;
  final bool disconnected;
  final ConnectionSession? connectionSession;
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
            if (disconnected)
              DisconnectedBanner(connectionSession: connectionSession),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 40,
              runSpacing: 16,
              children: [
                _PotMetric(value: table.pot),
                _TableMetric(
                    label: 'Street', value: table.street.toUpperCase()),
                _TableMetric(label: 'Round bet', value: '${table.currentBet}'),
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
                  ...table.communityCards.asMap().entries.map(
                        (entry) => _PublicCard(
                          key: Key('board-card-${entry.key}'),
                          card: entry.value,
                        ),
                      ),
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
            if (table.result != null) ...[
              Text('Awards', style: Theme.of(context).textTheme.titleMedium),
              ...table.result!.awards.map(
                (award) => Text(
                  '${_playerName(award.playerId)}: +${award.chips} chips',
                  textAlign: TextAlign.center,
                ),
              ),
              if (table.result!.revealedHands.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Showdown',
                    style: Theme.of(context).textTheme.titleMedium),
                ...table.result!.revealedHands.map(
                  (hand) => Text(
                    '${_playerName(hand.playerId)}: ${hand.holeCards.map((card) => '${card.rankSymbol}${card.suitSymbol}').join(' ')} — ${hand.handDescription}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: 20),
            ],
            Text('Players', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...table.players.map((player) => _TablePlayerRow(
                  player: player,
                  isDealer: player.id == table.dealerButtonPlayerId,
                  isSmallBlind: player.id == table.smallBlindPlayerId,
                  isBigBlind: player.id == table.bigBlindPlayerId,
                )),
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

  String _playerName(String playerId) {
    for (final player in table.players) {
      if (player.id == playerId) {
        return player.name;
      }
    }
    return playerId;
  }
}

class _PotMetric extends StatelessWidget {
  const _PotMetric({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Pot, $value chips',
      child: Container(
        key: const Key('pot-display'),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('POT', style: Theme.of(context).textTheme.labelLarge),
            Text(
              '$value',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onPrimaryContainer,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TablePlayerRow extends StatelessWidget {
  const _TablePlayerRow({
    required this.player,
    required this.isDealer,
    required this.isSmallBlind,
    required this.isBigBlind,
  });

  final PublicPlayerGameState player;
  final bool isDealer;
  final bool isSmallBlind;
  final bool isBigBlind;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      key: Key('player-row-${player.id}'),
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: player.acting ? colors.primaryContainer : colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: player.acting ? colors.primary : colors.outlineVariant,
          width: player.acting ? 3 : 1,
        ),
        boxShadow: player.acting
            ? [
                BoxShadow(
                    color: colors.primary.withValues(alpha: .18),
                    blurRadius: 10)
              ]
            : null,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: player.acting ? colors.primary : null,
          foregroundColor: player.acting ? colors.onPrimary : null,
          child: Text(player.name.characters.first.toUpperCase()),
        ),
        title: Text(
          player.name,
          style: player.acting
              ? const TextStyle(fontWeight: FontWeight.w800)
              : null,
        ),
        subtitle: Text(
          player.folded
              ? 'Folded'
              : '${player.chips} chips  •  ${player.streetBet} committed',
        ),
        trailing: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            if (isDealer) const _RoleMarker(label: 'D', tooltip: 'Dealer'),
            if (isSmallBlind)
              const _RoleMarker(label: 'SB', tooltip: 'Small Blind'),
            if (isBigBlind)
              const _RoleMarker(label: 'BB', tooltip: 'Big Blind'),
            if (player.acting)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'TURN',
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoleMarker extends StatelessWidget {
  const _RoleMarker({required this.label, required this.tooltip});

  final String label;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        key: Key('role-$tooltip'),
        label: tooltip,
        excludeSemantics: true,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Text(label, style: Theme.of(context).textTheme.labelSmall),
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
  const _PublicCard({super.key, required this.card});

  final model.Card card;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 118,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        '${card.rankSymbol}${card.suitSymbol}',
        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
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
      width: 88,
      height: 118,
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
