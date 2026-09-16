# Connection Contract

## Canonical input

The setup screen accepts one backend origin:

```text
http://192.168.1.50:8081
```

REST paths, WebSocket paths, credentials, queries, and fragments are rejected. The saved value has no trailing slash.

| Origin scheme | REST origin | WebSocket endpoint |
|---|---|---|
| `http` | canonical origin | `ws://<authority>/ws` |
| `https` | canonical origin | `wss://<authority>/ws` |

## Compatibility probe

```http
GET /api/health
Accept: application/json
```

Compatible response:

```json
{"status":"ok"}
```

Only a 2xx response with exact string status `ok` establishes compatibility. No room, player, card, or game state is returned.

## Diagnostic outcomes

| Outcome | Trigger | Required recovery UI |
|---|---|---|
| `connected` | Compatible response within timeout | Continue and save |
| `invalidInput` | Local validation failure | Explain format; keep editor open |
| `unreachable` | Timeout or transport failure | Retry; check Wi-Fi, LAN address, firewall; edit |
| `incompatible` | HTTP failure or unexpected body | Explain wrong service; edit |
| `disconnected` | Established live stream ends | Preserve last authoritative display; show disconnected; offer settings |

Messages exclude raw bodies, private cards, credentials, stack traces, and other players' private state.

## Application gate

- Without a saved compatible profile, launch enters setup before room actions.
- Room actions remain unavailable until the current session confirms compatibility.
- Edit and reset remain reachable from home.
- Every REST and live-update client receives endpoints derived from the same confirmed profile.

## Development transport boundary

- HTTP/WS is limited to trusted same-network debug builds and is rejected by shared endpoint validation when the injected debug transport policy is disabled.
- Android cleartext policy exists only in its debug source set. Apple cleartext policy exists only in a Debug-specific Info.plist; Profile and Release use the secure plist.
- Release/Profile artifacts contain no development cleartext exception and require HTTPS/derived WSS.
- Platform configuration grants no permissions beyond required networking.
- Public-network or store release requires a separate release-security review.
