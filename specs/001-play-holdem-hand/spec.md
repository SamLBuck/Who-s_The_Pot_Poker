# Feature Specification: Play One Texas Hold'em Hand

**Feature Branch**: `main`

**Created**: 2026-08-17

**Status**: Draft

**Input**: User description: "Enable a group in an existing private room to play one complete Texas Hold'em hand, with blinds, private cards, legal turn-based actions, all streets, settlement, privacy, and immutable rejection of invalid, out-of-turn, or stale actions. Side pots, tournaments, real money, accounts, persistent rooms, and reconnection are excluded."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Complete a Hand (Priority: P1)

As a host with at least two eligible players seated, I can start one Texas Hold'em hand so the group can play through betting and receive a final result.

**Why this priority**: Completing and settling a hand is the feature's primary value.

**Independent Test**: Seat two funded players, start a hand, take legal actions through all streets, and verify that the correct winner receives the conserved pot and everyone sees the result.

**Acceptance Scenarios**:

1. **Given** an idle private room with a host and at least two eligible seated players, **When** the host starts a hand, **Then** dealer and blind positions are assigned, blinds are posted, two private cards are dealt to each participant, and action begins with the correct player.
2. **Given** at least two players still contest the pot, **When** each betting round completes, **Then** play advances in order through flop, turn, river, and showdown with the correct public cards and first actor.
3. **Given** river betting is complete with multiple players remaining, **When** showdown occurs, **Then** the best five-card hand is determined, the result is shown, and the pot is awarded exactly once.
4. **Given** all players except one have folded, **When** the final fold is accepted, **Then** the hand ends immediately, the remaining player receives the pot without private-card revelation, and a fold-win result is shown.
5. **Given** fewer than two eligible players are seated or a hand is active, **When** the host attempts to start a hand, **Then** the attempt is rejected and state remains unchanged.

---

### User Story 2 - Act Legally in Turn (Priority: P2)

As a participant, I can see when it is my turn and submit legal actions for the current betting state, so play proceeds fairly.

**Why this priority**: Correct turn-taking and betting are necessary for a trustworthy outcome.

**Independent Test**: Start a three-player hand and exercise fold, check, call, bet, and raise, verifying turn order, commitments, pot totals, and street completion after each action.

**Acceptance Scenarios**:

1. **Given** it is a player's turn, **When** they submit a legal fold, check, call, bet, or raise for the current action opportunity, **Then** it is applied once and play advances correctly.
2. **Given** an illegal action or amount, **When** it is submitted, **Then** it is rejected with a useful reason and no state changes.
3. **Given** it is not a player's turn, **When** they act, **Then** the action is rejected and no state changes.
4. **Given** play has advanced since an action opportunity was issued, **When** that stale or duplicate action is submitted, **Then** it is rejected without changing chips, pot, turn, street, or result.
5. **Given** the current actor owes no chips but an existing wager means their legal aggressive action is raise, **When** action controls are displayed and used, **Then** the control is labeled Raise and submits a raise rather than a bet.

---

### User Story 3 - Preserve Private Cards (Priority: P3)

As a player, I can see my own hole cards while trusting that other players and the public table cannot see them unless legitimately revealed at showdown.

**Why this priority**: Private-card isolation is essential to fair poker.

**Independent Test**: Inspect every player view and the public table before and after showdown, verifying that each contains only authorized information.

**Acceptance Scenarios**:

1. **Given** private cards have been dealt, **When** a participant views the hand, **Then** they see exactly their two private cards plus public state.
2. **Given** a hand before showdown, **When** any participant or public table receives an update, **Then** no opponent private-card identities are present.
3. **Given** a showdown, **When** the result is displayed, **Then** only cards needed to substantiate the result are revealed and folded hands remain hidden.
4. **Given** a fold win, **When** the result is displayed, **Then** no private cards are publicly revealed.

### Edge Cases

- A player unable to post their assigned blind is ineligible and skipped; if fewer than two eligible participants remain, start fails without changes.
- Heads-up play assigns the dealer as small blind; the dealer acts first pre-flop and last after the flop.
- Folded players receive no further turns and cannot win the pot.
- A round ends only after every non-folded player has answered the latest wager and their street commitments are equal.
- A wager the player cannot fully cover, or one requiring all-in or side-pot handling, is rejected unchanged.
- Tied winners split the pot equally; an indivisible remainder chip goes to the first winner clockwise from the dealer.
- Duplicate, delayed, reordered, and post-settlement actions are stale and cannot affect the hand.
- An actor may legally check and raise at the same opportunity, such as the big blind after all other pre-flop players have matched the blind; the aggressive control must remain Raise even though the call amount is zero.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Only the host MUST be able to start a hand, only while no hand is active and at least two eligible players are seated.
- **FR-002**: A player MUST be eligible only when seated, available for the hand, and able to pay their assigned blind in full.
- **FR-003**: Starting MUST establish participants, dealer, blinds, and initial actor under standard Texas Hold'em rules, including heads-up rules.
- **FR-004**: The game MUST post both blinds into the pot before voluntary action and deal exactly two private cards to every participant without duplicate cards.
- **FR-005**: Each player view MUST contain public state and only that player's authorized private cards before showdown.
- **FR-006**: Public state MUST show seats, position indicators, street, community cards, pot, public statuses and commitments, current actor, action context, and final result, but no unrevealed private cards.
- **FR-007**: For the current actor, the game MUST determine legal choices among fold, check, call, bet, and raise, the call amount, and permitted wager range.
- **FR-008**: A wager MUST be accepted only when it meets the current minimum and maximum and the player can pay it in full; all-in wagers and wagers requiring side pots are unsupported.
- **FR-009**: An action MUST be accepted only from the current actor, for the current hand and action opportunity, and when its type and amount are legal.
- **FR-010**: Every accepted action MUST apply exactly once and correctly update commitments, chip balance, pot, status, and progression.
- **FR-011**: Invalid, out-of-turn, duplicate, and stale actions MUST return a useful reason and leave cards, balances, commitments, pot, turn, street, and result unchanged.
- **FR-012**: Pre-flop action MUST follow the big blind; post-flop action MUST begin with the first remaining player clockwise from the dealer, including correct heads-up behavior.
- **FR-013**: After a completed round with multiple players remaining, the game MUST advance through a three-card flop, one-card turn, one-card river, and showdown in order.
- **FR-014**: When only one player remains, the hand MUST end immediately and award them the pot without revealing private cards.
- **FR-015**: At showdown, the game MUST compare each non-folded player's best five-card combination from their hole and community cards using standard hand rankings.
- **FR-016**: The sole best hand MUST receive the full pot; tied best hands MUST split it equally, with any remainder going to the first tied winner clockwise from the dealer.
- **FR-017**: Settlement MUST conserve chips: player-held chips plus the active pot MUST remain constant from hand start through completion.
- **FR-018**: The immutable result MUST distinguish fold win, showdown win, and tie and show winners, awards, final community cards when dealt, and showdown winners' hand descriptions.
- **FR-019**: A completed hand MUST reject further actions and MUST be awarded no more than once.
- **FR-020**: This feature MUST remain within an existing private, non-persistent room and MUST NOT add tournaments, real money, accounts, persistent rooms, reconnection, side pots, or all-in play.
- **FR-021**: Player action controls MUST label and submit the exact action types in the current legal-action opportunity; whether the player owes chips MUST NOT cause a legal raise to be presented or submitted as a bet.

### Key Entities

- **Hand**: One bounded deal with participants, positions, street, cards, current action opportunity, pot, and completion status.
- **Hand Participant**: A seated player included in the hand, with chips, private cards, commitments, and active or folded status.
- **Betting Round**: Ordered actions and commitments for one street, complete when all remaining players have satisfied the current wager.
- **Player Action**: One player's intention for a specific action opportunity, including type and any amount.
- **Public Table State**: Information safe for all room viewers, excluding unrevealed private cards.
- **Private Player State**: Public state augmented only with the viewer's own cards and legal-action choices.
- **Hand Result**: The immutable outcome, winners, awards, and authorized showdown evidence.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In 100% of test hands with at least two eligible players, the group can progress from host start to exactly one settled fold-win or showdown result.
- **SC-002**: In 100% of tested pre-showdown views, players receive no opponent card identities and the public table receives no private-card identities.
- **SC-003**: In 100% of invalid, out-of-turn, duplicate, and stale action tests, observable state and chip totals are identical before and after rejection.
- **SC-004**: Across at least 100 representative hands covering every ranking category, fold wins, heads-up, multi-player play, and ties, all outcomes match standard Texas Hold'em rules.
- **SC-005**: In 100% of completed-hand tests, chips are conserved and the pot is awarded exactly once.
- **SC-006**: At least 90% of first-time test participants can identify whose turn it is, what is required, and who won without assistance.
- **SC-007**: In a local-room test with one table subscriber, 2-10 player subscribers, and at least 100 accepted or rejected actions, at least 95% of actions MUST produce an authoritative resulting snapshot or useful rejection for the submitting participant within 2 seconds of command submission.

## Assumptions

- The existing room supplies the host, seats, display names, fake-chip balances, and blind amounts for the session.
- Dealer position begins from an existing or fair initial position and rotates among eligible seats between hands.
- Players unable to cover their blind are skipped.
- Standard no-limit minimum-bet and minimum-raise rules apply, but all-in play is excluded because unequal all-ins can require side pots; every accepted wager must be fully covered without exhausting the acting player's stack.
- No player timeout or automatic action is included; the hand waits for the current actor.
- Players remain connected for the hand, consistent with reconnection being out of scope.
- Only non-folded hands needed to verify showdown are revealed; folded hands never are.
