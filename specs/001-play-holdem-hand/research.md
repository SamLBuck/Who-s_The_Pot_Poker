# Phase 0 Research: Play One Texas Hold'em Hand

## Authoritative command and update flow

**Decision**: Keep REST commands for start/action and publish a fresh server-generated snapshot over WebSockets after every accepted mutation. Rejections return a structured REST error and publish nothing.

**Rationale**: This matches the current architecture, makes mutation ownership explicit, and ensures rejected commands cannot accidentally appear as state transitions.

**Alternatives considered**: WebSocket commands were rejected because they add a second command model; client-side optimistic mutation was rejected because it violates server authority.

## Stale and duplicate action protection

**Decision**: Every hand has an opaque `handId`; every actionable state has an integer `actionVersion`. The controller submits both. The server accepts a command only when both equal the active hand and version, then increments the version exactly once after acceptance.

**Rationale**: Player identity and turn alone cannot distinguish a delayed action from a later turn belonging to the same player. A hand-scoped version handles retries, delay, reordering, and post-settlement commands deterministically.

**Alternatives considered**: Timestamps depend on clock agreement; per-command idempotency keys prevent duplicates but do not alone detect delayed actions; a global room version couples unrelated room changes to betting.

## Mutation atomicity and room concurrency

**Decision**: Serialize hand mutations within each room. Validate the full command against the current immutable opportunity before applying any card, chip, pot, turn, or street change; build snapshots only after the mutation commits.

**Rationale**: Concurrent REST calls can otherwise both pass turn checks or expose partially updated state. Room-local serialization is sufficient for the in-memory MVP.

**Alternatives considered**: Global locking reduces unrelated-room throughput; distributed locking is unnecessary without distributed or persistent rooms.

## Legal actions and no-all-in boundary

**Decision**: The server publishes typed legal actions with `amountToCall`, `minimumTarget`, and `maximumTarget`. BET/RAISE amounts mean the player's target total commitment for the current street. Maximums exclude any amount that exhausts the player's stack; CALL is omitted when it cannot be paid fully.

**Rationale**: Server-described bounds keep Flutter from recreating poker rules. Rejecting stack-exhausting actions provides an unambiguous MVP boundary that prevents all-in/side-pot states.

**Alternatives considered**: Client-calculated legality violates server authority; partial calls imply all-in logic; permitting equal-stack wagers creates all-in states even without an immediate side pot.

## Raise rules

**Decision**: Track the last full bet/raise increment. An opening bet is at least the big blind. A raise target is at least `currentBet + lastFullRaiseIncrement`; posting blinds initializes the increment to the big blind.

**Rationale**: Merely requiring a raise greater than the current bet accepts illegal under-raises. Explicit increment state makes legality deterministic.

**Alternatives considered**: Any positive increment is not standard no-limit Hold'em; fixed-limit increments contradict the specified no-limit assumption.

## Street progression and showdown

**Decision**: Accepted actions automatically advance the street when every active player has acted since the latest full raise and matched the current bet. The domain deals the flop, turn, and river and settles showdown without public manual-deal endpoints.

**Rationale**: Automatic transitions prevent clients from controlling cards or advancing an incomplete round.

**Alternatives considered**: Existing manual street endpoints are unsafe as public game controls and should be removed or made inaccessible outside tests.

## Privacy projections and showdown reveal

**Decision**: Maintain separate public and per-player DTOs. Public snapshots never contain live hole cards. At showdown, public results contain revealed hands only for non-folded players required to substantiate the outcome; fold wins reveal none. Logging must use identifiers and action metadata, never card-bearing private DTOs.

**Rationale**: Separate shapes make accidental serialization easier to detect and enforce the constitution across transport and tests.

**Alternatives considered**: One DTO with nullable or filtered hole cards risks mapper and broadcast mistakes; sending all hands at showdown unnecessarily reveals folded cards.

## Settlement and odd chips

**Decision**: Determine each active player's best five-card rank, find all equal winners, divide the pot equally, and distribute remainder chips one at a time to tied winners clockwise from the dealer. Record award amounts before zeroing the active pot.

**Rationale**: This is deterministic, conserves chips, and supports the clear result required by the specification.

**Alternatives considered**: Leaving remainders in the pot prevents complete settlement; awarding remainders to an arbitrary list order is not a stable poker rule.

## Client state handling

**Decision**: Flutter treats each received snapshot as authoritative, replaces local game state, enables controls only from the included legal actions, sends the displayed hand/version with commands, and shows structured rejection messages without locally advancing play.

**Rationale**: Snapshot replacement is simple for the MVP and prevents divergent derived state.

**Alternatives considered**: Client event reduction duplicates server transition logic; optimistic actions create rollback and privacy hazards.
