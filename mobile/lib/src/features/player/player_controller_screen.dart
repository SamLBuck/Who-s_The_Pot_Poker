import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/card.dart' as model;
import '../../models/private_player_state.dart';
import '../../models/room_state.dart';
import '../../network/api_client.dart';
import '../../network/connection_service.dart';
import '../../network/live_game_client.dart';
import '../connection/disconnected_banner.dart';

class JoinTableScreen extends StatefulWidget {
  const JoinTableScreen({super.key, required this.connectionSession});

  final ConnectionSession connectionSession;

  @override
  State<JoinTableScreen> createState() => _JoinTableScreenState();
}

class _JoinTableScreenState extends State<JoinTableScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roomCodeController = TextEditingController();
  final _displayNameController = TextEditingController();
  late final _apiClient = widget.connectionSession.createApiClient();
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
            playerToken: response['playerToken']?.toString() ?? '',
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
                'Could not join room. Check the room code and connection, then retry.')),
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
    this.playerToken = '',
    this.roomUpdates,
    this.playerUpdates,
    this.apiClient,
    this.connectionSession,
  });

  final RoomState initialRoom;
  final String playerName;
  final String playerId;
  final String playerToken;
  final Stream<RoomState>? roomUpdates;
  final Stream<PrivatePlayerState>? playerUpdates;
  final ApiClient? apiClient;
  final ConnectionSession? connectionSession;

  @override
  State<PlayerControllerScreen> createState() => _PlayerControllerScreenState();
}

class _PlayerControllerScreenState extends State<PlayerControllerScreen> {
  late final LiveGameClient? _roomLiveClient = widget.roomUpdates == null
      ? widget.connectionSession!.createLiveGameClient()
      : null;
  late final LiveGameClient? _playerLiveClient = widget.playerUpdates == null
      ? widget.connectionSession!.createLiveGameClient()
      : null;
  late final ApiClient _apiClient =
      widget.apiClient ?? widget.connectionSession!.createApiClient();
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
    if (_roomLiveClient != null) unawaited(_roomLiveClient.close());
    if (_playerLiveClient != null) unawaited(_playerLiveClient.close());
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

  void _subscribeToPlayer() {
    _playerSubscription = (widget.playerUpdates ??
            _playerLiveClient!.subscribeToPlayer(_room.code, widget.playerId,
                playerToken: widget.playerToken))
        .listen(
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
        setState(() => _connectionError =
            'Disconnected. Showing the last received state.');
      },
      onDone: () {
        if (mounted) {
          setState(() => _connectionError =
              'Disconnected. Showing the last received state.');
        }
      },
    );
  }

  Future<void> _act(String action, {int amount = 0}) async {
    if (_connectionError != null) return;
    setState(() {
      _isActing = true;
      _actionError = null;
    });
    try {
      await _apiClient.act(
        roomCode: _room.code,
        playerId: widget.playerId,
        playerToken: widget.playerToken,
        handId: _privateState!.handId,
        actionVersion: _privateState!.actionVersion,
        action: action,
        amount: amount,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _actionError = error is ApiException
          ? error.toString()
          : 'Action failed. Check your connection and wait for the latest state.');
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
              _privateState?.handComplete == true
                  ? 'Hand complete. See the result below.'
                  : inHand
                      ? 'Hello ${widget.playerName}.'
                      : 'Waiting for the host to start the table, ${widget.playerName}.',
            ),
            const SizedBox(height: 20),
            if (_connectionError != null) ...[
              DisconnectedBanner(connectionSession: widget.connectionSession),
              const SizedBox(height: 16),
            ],
            if (_privateState != null) ...[
              if (_privateState!.handComplete &&
                  _privateState!.result != null) ...[
                Text(_privateState!.result!.summary,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
              ],
              _HoleCardsView(state: _privateState!),
              const SizedBox(height: 16),
              _ActionPanel(
                state: _privateState!,
                isActing: _isActing || _connectionError != null,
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

class _HoleCardsView extends StatelessWidget {
  const _HoleCardsView({required this.state});

  final PrivatePlayerState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Your cards', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Row(
          children: state.holeCards
              .map((card) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _PlayingCard(card: card),
                  ))
              .toList(),
        ),
        const SizedBox(height: 12),
        Text(
          '${state.street.toUpperCase()}  •  ${state.chips} chips  •  Pot ${state.pot}',
        ),
        if (state.folded) const Text('You folded this hand.'),
      ],
    );
  }
}

class _PlayingCard extends StatelessWidget {
  const _PlayingCard({required this.card});

  final model.Card card;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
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

class _ActionPanel extends StatelessWidget {
  const _ActionPanel({
    required this.state,
    required this.isActing,
    required this.onAction,
  });

  final PrivatePlayerState state;
  final bool isActing;
  final Future<void> Function(String action, {int amount}) onAction;

  @override
  Widget build(BuildContext context) {
    final opportunity = state.actionOpportunity;
    final canCheck = opportunity?.legalActions.contains('CHECK') == true;
    final aggressiveAction = opportunity?.legalActions.contains('BET') == true
        ? 'BET'
        : opportunity?.legalActions.contains('RAISE') == true
            ? 'RAISE'
            : null;
    final passiveAction = opportunity?.legalActions.contains('CHECK') == true
        ? 'CHECK'
        : opportunity?.legalActions.contains('CALL') == true
            ? 'CALL'
            : state.amountToCall == 0
                ? 'CHECK'
                : 'CALL';
    final controlsEnabled = state.acting &&
        opportunity != null &&
        !state.handComplete &&
        !state.folded &&
        !isActing;
    final status = state.handComplete
        ? 'Hand complete. Waiting for the next hand.'
        : state.folded
            ? 'You folded. Waiting for the hand to finish.'
            : state.acting
                ? canCheck
                    ? 'It is your turn. You may check or ${aggressiveAction == 'RAISE' ? 'raise' : 'bet'}.'
                    : 'It is your turn. Call ${state.amountToCall} chips, raise, or fold.'
                : 'Waiting for your turn.';

    final colors = Theme.of(context).colorScheme;
    final showTurn = state.acting && !state.handComplete && !state.folded;
    return AnimatedContainer(
      key: const Key('action-panel'),
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.all(showTurn ? 20 : 0),
      decoration: BoxDecoration(
        color: showTurn ? colors.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: showTurn ? Border.all(color: colors.primary, width: 3) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            showTurn ? 'YOUR TURN' : 'Your action',
            style: (showTurn
                    ? Theme.of(context).textTheme.headlineSmall
                    : Theme.of(context).textTheme.titleLarge)
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(status),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: controlsEnabled &&
                        opportunity.legalActions.contains('FOLD') == true
                    ? () => onAction('FOLD')
                    : null,
                child: const Text('Fold'),
              ),
              FilledButton.tonal(
                onPressed: controlsEnabled &&
                        (opportunity.legalActions.contains('CHECK') == true ||
                            opportunity.legalActions.contains('CALL') == true)
                    ? () => onAction(passiveAction)
                    : null,
                child: Text(passiveAction == 'CHECK'
                    ? 'Check'
                    : 'Call ${state.amountToCall}'),
              ),
              FilledButton(
                onPressed: controlsEnabled && aggressiveAction != null
                    ? () => _chooseAmount(context, aggressiveAction)
                    : null,
                child: Text(aggressiveAction == 'RAISE' ? 'Raise' : 'Bet'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _chooseAmount(
      BuildContext context, String aggressiveAction) async {
    var enteredAmount = '';
    final amount = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(aggressiveAction == 'RAISE' ? 'Raise to' : 'Bet amount'),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.number,
          onChanged: (value) => enteredAmount = value,
          decoration: InputDecoration(
            labelText: 'Total street bet',
            helperText: state.actionOpportunity?.minimumTarget == null
                ? null
                : '${state.actionOpportunity!.minimumTarget}-${state.actionOpportunity!.maximumTarget}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              int.tryParse(enteredAmount),
            ),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    final opportunity = state.actionOpportunity;
    if (amount != null &&
        opportunity != null &&
        amount >= (opportunity.minimumTarget ?? 1) &&
        amount <= (opportunity.maximumTarget ?? amount)) {
      await onAction(aggressiveAction, amount: amount);
    }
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
