# WebSocket Event Contract

Endpoint: `/ws`. Clients subscribe after connection; server messages are authoritative snapshots.

## Client subscriptions

```json
{ "type": "subscribe_table", "roomCode": "ABC123" }
```

```json
{ "type": "subscribe_player", "roomCode": "ABC123", "playerId": "player-id", "playerToken": "secret-player-token" }
```

`subscribe_player` requires the secret token returned for that `playerId` by the
room-join response. A missing or mismatched token returns `UNAUTHORIZED_PLAYER`
and does not register the session for private snapshots. Public room/table
subscriptions do not require a player credential.

## Public table snapshot

`type: table_state` carries `state` with `handId`, `actionVersion`, `street`, positions, actor, blinds, current bet, pot, board, public player states, completion status, and optional result. The schema intentionally has no live hole-card property.

## Private player snapshot

`type: player_state` is routed only to the matching room/player subscription. Its `state` includes the public hand context, the recipient's two `holeCards`, and an optional `actionOpportunity` containing legal actions and wager bounds.

## Completed result

Both snapshot audiences receive the immutable result. For `FOLD_WIN`, `revealedHands` is empty. For `SHOWDOWN`, it contains only non-folded hands required to substantiate winners and ties.

## Error event

```json
{ "type": "error", "code": "INVALID_SUBSCRIPTION", "message": "Player is not in this room." }
```

Authorization failures use `UNAUTHORIZED_PLAYER`. Errors contain no private
cards, credentials, or internal state. An action rejected over REST does not
cause a state event.

## Ordering rules

- `actionVersion` increases monotonically within a hand.
- Clients ignore snapshots for an older hand/version than the state already displayed.
- A newly subscribed client receives the latest authorized snapshot.
- Reconnection behavior beyond a fresh subscription is outside scope.
