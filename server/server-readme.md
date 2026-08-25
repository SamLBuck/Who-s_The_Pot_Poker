# Who's the Pot Server

Spring Boot backend for the MVP.

Responsibilities:

- Create and join private rooms.
- Own all authoritative game state.
- Deal cards and validate legal actions.
- Broadcast public table state over WebSockets.
- Send each player only their allowed private view.

Betting limitation:

- All-in and side pots are not implemented yet.
- Betting actions that require more chips than the player has are rejected instead of creating an all-in state.
- For `BET` and `RAISE`, the request `amount` is the target total bet for the current betting round.
- Every action includes the server-issued `handId` and `actionVersion`; stale, duplicate, and reordered actions are rejected without a broadcast or state change.
- Betting streets advance automatically when action is complete. Clients cannot manually deal community cards.
- Calls, bets, and raises that would exhaust a stack are rejected because all-in and side-pot play is outside the MVP.

Run locally:

```sh
mvn spring-boot:run
```

Health check:

```text
GET /api/health
```
