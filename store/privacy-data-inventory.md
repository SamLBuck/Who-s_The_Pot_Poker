# Privacy and Data Inventory Draft

Status: repository-derived draft for owner and legal review. This is not a
published privacy policy and must not be copied into store forms without
confirming the final hosting, logging, retention, and third-party services.

## Current client behavior

Persisted on the device:

- The last successfully validated backend origin.
- The local timestamp of its successful validation.

Held in memory during a game:

- Room code and public room/game state.
- Player name and player identifier.
- Player capability token and host administrator capability.
- The current player's authorized private cards.

Sent to the user-selected backend:

- Health requests.
- Room create/join requests, including a player-selected display name.
- Start/action commands and capability authorization.
- Public-table and private-player WebSocket subscriptions.

The current mobile dependencies include Flutter, HTTP, WebSocket, and local
preferences support. No advertising, analytics, crash-reporting, push
notification, contact, camera, microphone, location, or tracking SDK is
declared in the repository.

## Current server behavior

- Rooms, display names, capabilities, game state, and subscriptions are stored
  only in process memory.
- State is lost on server restart.
- No application database is used by the current server.
- No explicit request-body logging, analytics, advertising, or tracking
  integration is present.
- Default platform/proxy logs and future hosting services still require a
  separate review; repository inspection cannot prove what an operator records.

## Decisions required before publication

- Operator/developer legal identity and privacy contact.
- Public privacy-policy and support URLs.
- Hosted service versus user-selected/self-hosted servers.
- Server log contents and retention period.
- Room, name, capability, and gameplay retention/deletion rules.
- Hosting providers, monitoring, crash reporting, analytics, or support tools.
- Whether IP addresses or device/network identifiers are retained by the
  operator or infrastructure.
- User request/deletion process where applicable.
- Age audience and simulated-gambling disclosures.

## Store-form cautions

- Do not claim that no data is collected merely because the current server uses
  memory. Player names and gameplay data are transmitted to a backend as part of
  core functionality.
- Do not declare tracking or advertising unless the final release adds it.
- Re-evaluate this inventory whenever a dependency, hosting provider, logging
  policy, analytics tool, account system, or persistence layer changes.
