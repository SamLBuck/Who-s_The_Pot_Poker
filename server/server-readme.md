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

Run locally:

```sh
mvn spring-boot:run
```

Health check:

```text
GET /api/health
```
