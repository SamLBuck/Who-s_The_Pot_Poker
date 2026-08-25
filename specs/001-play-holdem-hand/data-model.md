# Data Model: Play One Texas Hold'em Hand

## Room

- `roomCode`: private-room identifier
- `administratorId`: host credential used to authorize start
- `seats`: ordered collection of Player Seats
- `dealerSeatIndex`: position retained between hands
- `activeHand`: zero or one Hand

Rules: only one active hand; mutations are serialized per room; room state is process-memory only.

## Player Seat

- `playerId`, `displayName`
- `seatIndex`: stable clockwise ordering
- `chips`: non-negative fake-chip balance
- `available`: whether eligible to enter a new hand

Eligibility: seated, available, and able to cover the blind assigned after ineligible seats are skipped. At least two eligible seats are required.

## Hand

- `handId`: opaque identifier unique within the room session
- `status`: `PREFLOP | FLOP | TURN | RIVER | COMPLETE`
- `completionReason`: absent while active; then `FOLD_WIN | SHOWDOWN`
- `participants`: ordered Hand Participants
- `dealerPlayerId`, `smallBlindPlayerId`, `bigBlindPlayerId`
- `smallBlind`, `bigBlind`
- `communityCards`: 0, 3, 4, or 5 unique cards according to street
- `pot`: sum of committed, unawarded chips
- `currentBet`: highest street commitment
- `lastFullRaiseIncrement`: minimum increment governing the next raise
- `currentActorPlayerId`: present only while awaiting action
- `actionVersion`: increases after every accepted action/automatic transition
- `result`: present only when complete

Invariants: all dealt cards are unique; exactly one actor while active; pot equals unawarded total commitments; total seat chips plus pot is conserved; completed hands have no actor and cannot mutate.

State transitions:

```text
room idle --host start--> PREFLOP
PREFLOP --round complete--> FLOP
FLOP --round complete--> TURN
TURN --round complete--> RIVER
RIVER --round complete--> COMPLETE (SHOWDOWN)
any active street --only one active participant--> COMPLETE (FOLD_WIN)
```

## Hand Participant

- `playerId`, `seatIndex`, `startingChips`, `chips`
- `holeCards`: exactly two cards, private until authorized showdown
- `streetCommitment`, `totalCommitment`
- `status`: `ACTIVE | FOLDED`
- `actedSinceLastFullRaise`: betting-round completion marker

Rules: chips and commitments are non-negative; folded status is irreversible; a participant cannot make a commitment that exhausts or exceeds their stack because all-ins are excluded.

## Action Opportunity

- `handId`, `actionVersion`, `actorPlayerId`
- `legalActions`: subset of `FOLD | CHECK | CALL | BET | RAISE`
- `amountToCall`
- optional `minimumTarget`, `maximumTarget` for BET/RAISE

Rules: an opportunity is invalidated by the next accepted action, street transition, or settlement. Bounds are server-derived target street commitments.

## Player Action Command

- `playerId`, `handId`, `actionVersion`
- `action`
- optional `amount`: required only for BET/RAISE and interpreted as target street commitment

Validation order: room/hand exists; hand active; hand and version match; player is actor; action offered; amount valid. Any failure produces no mutation.

## Public Table State

- Hand identity/version, street, board, pot, bet/blind values
- Public participant fields: name, seat, chips, commitments, folded/acting status
- Position and actor identifiers
- Result after completion

Privacy: contains no `holeCards` field. Showdown evidence appears only inside the completed Result.

## Private Player State

- All public state needed by a controller
- Recipient `playerId` and exactly their own `holeCards`
- Their Action Opportunity when acting; otherwise no legal-action controls

Privacy: one recipient only; never broadcast to another player or table subscriber.

## Hand Result

- `completionReason`
- `awards`: winner player IDs and exact chip amounts
- `summary`
- `communityCards`: final dealt board
- `revealedHands`: showdown-only player IDs, cards, category, and best-five description

Rules: immutable; awards sum to the pre-settlement pot; fold wins have no revealed hands; folded participants never appear in revealed hands.
