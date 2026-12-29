# Who's the Pot — Product Decisions

**Recorded:** December 27, 2026; consolidated December 28, 2026  
**Status:** Canonical product decision record; not a claim that features are implemented.

Read this before planning or implementing feature changes. It consolidates the December 27 decision document and the subsequent product-design discussion. **Settled decisions define the intended consumer MVP**, except where explicitly gated or deferred. Existing `PROJECT_SPEC.md`, `specs/`, and release documentation describe earlier milestones and baseline behavior; reconcile conflicting requirements explicitly when planning new work rather than silently reverting to the earlier scope. Keep this file updated when Sam confirms new decisions.

## Settled product decisions

### PD-01 — Product model
- Casual, private, same-room Texas Hold'em for friends, with virtual chips only. No real-money settlement, accounts, public matchmaking, or rankings.
- Optimize for low setup friction and a fun, trustworthy home-game experience, not a casino simulation.

### PD-02 — Central backend and durable authoritative state
- Use an operated central internet-connected backend, including when everyone is physically together. Offline play and consumer-facing manual backend address entry are not required.
- Preserve the existing server-authoritative model: the Java/Spring Boot backend decides cards, turns, legal actions, stacks, awards, and game state; clients do not simulate authoritative outcomes.
- Persist authoritative state after every accepted action so interrupted hands can recover after a server interruption. Storage implementation, expiry, and operational architecture remain design decisions.
- Rationale: avoids maintaining separate offline/multiplayer engines and reduces onboarding friction. Public exposure still requires the security, TLS, privacy, and operational work identified in `RELEASE_READINESS.md`; a working local build is not permission to expose the backend.

### PD-03 — Accountless joining
- Players join with a nickname and a QR code or short room code; no registration, email, password, or sign-in.
- Keep steps minimal. Prefer remembering the last nickname locally. The ideal QR is usable from a normal camera and reaches the appropriate room without manual server configuration.
- The proposed deep-link behavior (open installed app where appropriate, otherwise browser) is an implementation preference, not a finalized mechanism.

### PD-04 — Browser participation (approved direction; launch readiness gated)
- A player should be able to scan a QR/link and join in the mobile browser without installing an app. Native participation remains available.
- Prefer reusing the Flutter codebase and target essential controller gameplay on current mobile Safari and Chrome. Avoid a separate web client or Bluetooth discovery unless evidence warrants it.
- Rationale: one host installation should not force the whole group to install an app. Browser lifecycle, cold-start performance, and recovery introduce additional risk.
- **Gate:** automate create/join via link/room code, multiplayer hands, private-card isolation, reconnect/refresh, and representative layouts. Prototype a complete multi-player browser hand and recovery. Perform a small real-device smoke test on iPhone and Android: scan QR, join, play, lock/refresh, and verify recovery. Prefer automation for repeatable coverage; this smoke test is not evidence of exhaustive production reliability.
- Promote browser play to launch-ready when that gate is satisfied; if disproportionately difficult, revisit scope with Sam rather than silently drop it or declare it proven.

### PD-05 — Original-device recovery only
- A disconnected player can return to the same seat, chips, and authorized cards/game state using the original app installation or browser session, without an account.
- Refresh, app close/reopen, or brief connection loss should not create a second player or reset a stack when the original session remains recoverable.
- Use a private session credential (the token mechanism is a design direction). Do not reveal another player's information or allow room code/nickname alone to reclaim a seat.
- No arbitrary cross-device transfer or account recovery in the MVP. Clearing local session material or changing device/browser is not a guaranteed recovery path.
- Planned shared-controller pairing in PD-09 is a distinct, explicitly authorized mode, not arbitrary cross-device session recovery.

### PD-06 — Disconnects, turn handling, and administrator recovery
- Disconnection is not departure. A disconnected player retains seat and chips.
- At a disconnected player's turn, wait for reconnection or an explicit administrator force-fold. Admin may force-fold only a disconnected player who is the current actor, never a connected player; no automatic countdown/auto-fold in the MVP.
- Reconnection restores the current authoritative state; it cannot undo an already accepted fold or other action.
- If the original admin disconnects, pause and wait for that admin to reconnect; do not silently transfer control.
- An optional 60- or 120-second automatic fold countdown with admin override was discussed and deferred.
- The table creator initially holds admin authority. Exact additional powers remain open (see below).

### PD-07 — Departure and seating
- Keep a disconnected player's seat until the admin explicitly removes them; do not treat network interruption as a permanent departure.
- Proposed lifecycle details discussed: new players may join during a session but enter active play at the next hand; permanent removal takes effect between hands, preserving chips already committed to the pot. Confirm exact semantics in the next specification.

### PD-08 — Table display and player controls
- A dedicated live table display can run on a phone, laptop, or TV-connected device. Show community cards, pot, current actor, and game actions; the pot is an engaging animated centerpiece.
- Betting, checking, calling, raising, and folding happen on controller phones, not on the public table display; the table reacts to game events.
- The exact animation and presentation are open. No split-screen on the centerpiece phone.

### PD-09 — Phone-in-the-pot / shared controller
- A player contributing their phone as the centerpiece still plays.
- Another player's controller phone, preferably the player immediately to their right, temporarily serves both players via a privacy-protected handoff. The centerpiece phone stays in table mode.
- Shared-controller mode is optional: when a separate laptop/TV is the display, each player can use their own controller.
- Intended interaction:
  1. Identify the pot-phone owner and choose a sharing partner during setup.
  2. Partner normally sees only their own cards and controls.
  3. Before physical handoff, show a neutral, obscured privacy screen revealing neither player's cards.
  4. Once the pot owner receives the phone, they explicitly enter their own private view and perform their permitted action.
  5. Obscure again before returning the device, then restore the partner's own view.
  6. Support a safe out-of-turn peek without disrupting the partner's active action.
  7. Keep two distinct server identities, stacks, cards, and legal actions. Never merge players because they share a controller.
- Shared-controller approach is decided; prompts, authorization, handoff timing, privacy safeguards, and usability are not finalized.

### PD-10 — Prototype configuration
- Use simple predefined starting stacks and blinds in version one; defer user configurability.
- Actual numerical defaults are **not decided**; do not treat the existing code's values as approved product defaults.

## Decisions still requiring research or owner confirmation

- Starting stack/blind values and stack-to-big-blind ratios: benchmark established casual poker apps.
- Betting shortcuts and amount entry: evaluate preflop raise multiples, postflop pot fractions, call/raise/all-in controls, and custom input. All-in and side-pot behavior is currently unsupported; exact future scope remains open.
- Rebuys and busted players: host-approved extra chips were proposed, but no decision was reached. Do not assume self-service or host-approved rebuys are already approved.
- More detailed admin powers (start/pause/end, seat removal, whether/how authority may ever transfer); preserve the settled rules in PD-06 and PD-07.
- Exact join/deep-link behavior, credential lifecycle, retention, presence detection, recovery UX, and behavior if local session credentials are lost.
- Shared-controller authentication, safe switching, visual handoff cues, out-of-turn peek behavior, and prevention of mistaken actions.
- Centerpiece animation/presentation.
- Hosting provider, deployment architecture, budget, data retention and privacy, and remaining store-release decisions.
- Resolve remaining baseline spec discrepancies (e.g., supported player count) as needed; they were not settled in this discussion.

## Development handoff

1. Inspect the actual Java and Flutter code and current validation evidence before implementation; do not assume these product decisions have already shipped.
2. Review [the baseline project spec](../PROJECT_SPEC.md), [release readiness](../RELEASE_READINESS.md), and existing feature specifications in `specs/`. Write new/revised specs and acceptance criteria for the approved direction, noting which earlier assumptions are superseded.
3. Prioritize hosted/accountless join and session recovery, then room lifecycle and remaining product flows; shared-controller design may be planned alongside them but do not conflate it with general recovery.
4. Use automated tests for server-authoritative behavior, chip conservation, action idempotency, privacy, browser/client contracts, and layout. Reserve human/device checks for the things automation cannot faithfully cover. Never mark a validation task passed without evidence.
5. Keep gameplay code unchanged until the owner authorizes implementation. Update this decision record with owner-confirmed choices; identify proposals and unresolved items explicitly.

Source: December 27 standalone decision document and subsequent product-design conversation. The decision record is the source of intended requirements, not proof of implementation.
