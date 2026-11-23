# Quickstart Validation: Play One Texas Hold'em Hand

## Prerequisites

- Java 21 and Maven
- Flutter with Dart SDK 3.6+
- Two or more devices/emulators, or widget/integration test clients

The command and event shapes are in [contracts/rest-api.yaml](contracts/rest-api.yaml) and [contracts/websocket-events.md](contracts/websocket-events.md). Domain invariants are in [data-model.md](data-model.md).

## Automated validation

From `server/`:

```powershell
mvn test
```

Expected: domain and room tests pass for blinds, heads-up order, legal-action bounds, every street, fold settlement, every hand category, ties/odd chips, stale and concurrent command rejection, chip conservation, and public/private serialization. At least 100 deterministic representative hands pass, covering every ranking category, heads-up and multiplayer play, fold wins, ties, odd chips, chip conservation, and award-once behavior.

From `mobile/`:

```powershell
flutter pub get
flutter analyze
flutter test
```

Expected: models parse both snapshot audiences, the public table never renders hole cards, the controller renders only its own cards and server-offered actions, stale controls disable after a new version, and completed results are clear.

### Validation record (2026-08-17)

- Baseline server suite: 16 tests passed before implementation.
- Final server suite: 20 tests passed, including action-version replay, legal-action bounds, unsupported all-in, privacy shape, betting, showdown, room authority, and broadcaster coverage.
- Flutter formatting completed successfully. Flutter/Dart analysis did not finish within two 120-second attempts in this environment, so mobile static/test validation must be rerun locally before release.
- Automated implementation pass (2026-08-24): 32 server tests passed with zero failures, errors, or skips. Coverage includes REST/WebSocket contracts, 108 deterministic completed hands spanning every ranking category, odd-chip and award-once behavior, concurrent same-version rejection, privacy routing, and a 100-action latency sample whose complete test finished in under one second.
- Flutter validation (2026-08-24): `dart analyze` reported no issues and all 6 Flutter tests passed, including table-result and player-control widget coverage.
- Convergence implementation validation (2026-08-25): all 36 server tests passed; `dart analyze` reported no issues; and all 7 Flutter tests passed. Added coverage includes assigned-blind eligibility boundaries, stable REST and WebSocket rejection codes, explicit table positions, typed awards/showdown rendering, and retired-hand snapshot rejection.
- Usability-hierarchy implementation validation (2026-08-25): `dart analyze` reported no issues and all 10 Flutter tests passed. Coverage includes exact check-or-raise submission, dominant active-turn and secondary waiting states, a responsive 1280x720 public-table view, enlarged board cards, prioritized pot display, accessible compact role markers, and neutral commitment wording.
- Automated regression rerun (2026-11-19): the Dockerized Maven build passed all 44 server tests, including controller-visible rejection latency and concurrency regressions; `flutter analyze` reported no issues, and all 63 Flutter tests passed. A temporary runtime container also returned the exact `{"status":"ok"}` health response while running under the configured non-root account.
- T051 remains pending because SC-006 requires a moderated evaluation with at least 10 real first-time participants. Final release validation T052 remains gated on that result.

## First-time participant usability validation

Test with at least 10 participants who have not previously used the application.

For each participant, record whether they can identify without assistance:

1. Whose turn it is.
2. What action or amount is required.
3. Who won the completed hand and how the pot was awarded.

SC-006 passes when at least 90% of participants answer all three correctly.

## End-to-end happy path

1. Start the server with `mvn spring-boot:run` from `server/`.
2. Start Flutter clients with `flutter run` from `mobile/`.
3. Create one private room, join at least two funded players, open one table display, and subscribe each controller as its player.
4. As host, start the hand. Verify blinds, dealer, current actor, pot, and two cards visible only on each matching controller.
5. Submit only displayed legal actions until flop, turn, and river advance automatically.
6. Complete river action and verify the result names every winner, award, board, and showdown hand description.
7. Confirm final player chips equal initial total chips and the settled pot is zero.

## Fold-win path

Start another isolated test room/hand and fold until one participant remains. Verify immediate settlement, a clear fold-win award, no revealed hole cards, and no further enabled actions.

## Rejection and immutability checks

Capture current public/private snapshots, then attempt each of the following:

- action by a non-current player;
- action not included in `legalActions`;
- BET/RAISE below minimum, above maximum, or exhausting the stack;
- replay of an already accepted `handId` and `actionVersion`;
- action from a prior hand or version;
- start by a non-host, with too few eligible players, or during an active hand.

Expected: each request returns the matching structured rejection, emits no state update, and leaves every captured card, chip, commitment, pot, actor, street, version, and result unchanged.

## Privacy inspection

Inspect table and player WebSocket payloads throughout the hand. The table payload must never contain live hole cards; each player payload must contain only that player's cards. At fold settlement no cards are revealed. At showdown only authorized non-folded hands appear in result evidence. Logs must not contain private-card payloads.
