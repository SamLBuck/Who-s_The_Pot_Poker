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

For physical devices on the same trusted LAN, bind the development server to
all host interfaces explicitly:

```powershell
mvn spring-boot:run "-Dspring-boot.run.arguments=--server.address=0.0.0.0"
```

Find the Windows host's active private IPv4 address with:

```powershell
Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' }
```

Allow inbound TCP port 8081 only on the Windows **Private** firewall profile.
Do not create a public-profile rule or expose this development server to the
internet. Guest Wi-Fi and access-point client isolation may prevent devices
from reaching each other even when they show the same network name.

Health check:

```text
GET /api/health
```

Before opening the Flutter application, verify from the physical device that
`http://<windows-lan-address>:8081/api/health` returns exactly
`{"status":"ok"}`. Enter `http://<windows-lan-address>:8081` in the app; never
use `localhost` or `127.0.0.1` for a backend running on another computer.
