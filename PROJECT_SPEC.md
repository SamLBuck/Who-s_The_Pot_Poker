# Who's the Pot - MVP Spec

> **Baseline specification.** Read [docs/PRODUCT_DECISIONS.md](docs/PRODUCT_DECISIONS.md) before planning changes. The later owner-confirmed decisions establish the new consumer target (including central hosting, durability, browser participation gates, recovery, and shared controllers). Reconcile these changes in revised feature specifications; this original MVP spec is retained as the earlier baseline, not a claim that its original constraints still define the target.

Who's the Pot is a same-room poker tool for friends.

## Core product idea

One phone acts as the public table display. Other phones act as private player controllers.

The goal is low-friction poker, not a realistic casino platform.

## MVP constraints

- No real money.
- Fake chips only.
- No accounts.
- Private rooms only.
- Texas Hold'em only.
- Room code / QR joining.
- In-memory backend state is acceptable for MVP.
- No public matchmaking.
- No rankings.
- No long-term profiles.

## Core user flow

1. Host opens the app and starts a table.
2. Host phone enters Table Mode.
3. Table Mode shows a short room code and QR code.
4. Other players join from their own phones.
5. Each player enters a display name.
6. Host starts the game once at least two players have joined.
7. Table phone shows public game state.
8. Player phones show private cards and action buttons.

## Architecture rules

- Backend is authoritative.
- Clients never decide cards, winners, legal moves, or chip movement.
- Table client receives only public state.
- Player clients receive public state plus their own private state.
- A player client must never receive another player's hole cards.
- Keep code simple and readable.
- Prefer working MVP behavior over clever architecture.

## MVP features

### Room setup

- Create room.
- Generate short unique room code.
- Join room by room code.
- Prevent duplicate display names in one room.
- Track players and seats.
- Broadcast room state when players join or leave.

### Table Mode

Shows:

- Room code.
- QR code placeholder or real QR code.
- Player list.
- Game phase.
- Community cards.
- Pot.
- Current bet.
- Whose turn it is.
- Winner summary after each hand.

### Player Mode

Shows:

- Player name.
- Hole cards.
- Chip count.
- Current call amount.
- Legal action buttons.
- Waiting status when it is not the player's turn.

### Poker gameplay

Support basic Texas Hold'em:

- 2–8 players.
- Starting chip count.
- Dealer button.
- Small blind and big blind.
- Pre-flop, flop, turn, river.
- Fold.
- Check.
- Call.
- Bet.
- Raise.
- Showdown.
- Award pot.
- Rotate dealer after each hand.

All-in and side pots can be simplified for early MVP. If not implemented, prevent invalid actions and clearly document the limitation.

## Non-goals for MVP

Do not build:

- Real-money betting.
- Public lobbies.
- User accounts.
- Friend lists.
- Tournaments.
- Ranked play.
- Cosmetics.
- Deep statistics.
- Multiple poker variants.
- Database persistence unless specifically requested.
- Casino-style compliance features.

## Design tone

The app should feel like a party/home-game tool, not a gambling platform.

Prioritize:

- Fast setup.
- Big readable table display.
- Clear player actions.
- Minimal confusion.
- Fun winner reveal.
- Trustworthy chip and pot handling.

## Success criteria

The MVP is successful if:

- A group can start a table in under one minute.
- Players understand the difference between Table Mode and Player Mode.
- A full hand can complete without manual correction.
- The pot and chip counts are trustworthy.
- People naturally look at the center phone.
- The app feels easier than managing physical chips.