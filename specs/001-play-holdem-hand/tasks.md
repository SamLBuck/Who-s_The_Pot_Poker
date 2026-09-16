# Tasks: Play One Texas Hold'em Hand

**Input**: Design documents from `/specs/001-play-holdem-hand/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: Required by the project constitution for game rules, privacy boundaries, chip conservation, room lifecycle, WebSocket broadcasting, and client contract changes. Test tasks precede their corresponding implementation tasks.

**Organization**: Tasks are grouped by user story so each story can be implemented and validated as a coherent increment.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel because it changes different files and has no dependency on an incomplete task in the same group
- **[Story]**: Maps the task to User Story 1, 2, or 3
- Every task names an exact file path
- An implementation checkbox records that the described code exists; it does not declare its story complete.
- A story checkpoint is satisfied only when all implementation and test tasks in that story are checked and the independent test passes.
- The feature cannot be declared complete while any constitution-required test task is unchecked or failing.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Capture a clean baseline and create shared contract-test structure before changing gameplay.

- [X] T001 Run the existing server test suite from `server/pom.xml` and record any pre-existing failures in `specs/001-play-holdem-hand/quickstart.md`
- [X] T002 [P] Run Flutter analysis and tests from `mobile/pubspec.yaml` and record any pre-existing failures in `specs/001-play-holdem-hand/quickstart.md`
- [X] T003 [P] Create REST hand-command contract test scaffolding in `server/src/test/java/com/whosthepot/room/RoomControllerHandContractTests.java`
- [X] T004 [P] Create WebSocket payload contract test scaffolding in `server/src/test/java/com/whosthepot/game/GameSocketContractTests.java`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Add shared hand identity, versioning, error, and legal-action types required by every story.

**âš ï¸ CRITICAL**: No user-story implementation begins until this phase is complete.

- [X] T005 [P] Add hand-scoped identity and monotonically increasing action-version value semantics in `server/src/main/java/com/whosthepot/game/HandState.java`
- [X] T006 [P] Add server-described action type, call amount, and BET/RAISE target bounds in `server/src/main/java/com/whosthepot/game/ActionOpportunity.java`
- [X] T007 [P] Extend action commands with `handId` and `actionVersion` validation fields in `server/src/main/java/com/whosthepot/room/BettingActionRequest.java`
- [X] T008 [P] Define stable hand rejection codes and state-safe exception data in `server/src/main/java/com/whosthepot/room/HandActionException.java`
- [X] T009 Map hand rejections to structured HTTP responses without card-bearing fields in `server/src/main/java/com/whosthepot/room/RoomExceptionHandler.java`
- [X] T010 Extend accepted command responses with hand identity and accepted version in `server/src/main/java/com/whosthepot/room/HandActionResponse.java`
- [X] T011 Serialize each room's start/action mutations and publish snapshots only after successful commit in `server/src/main/java/com/whosthepot/room/Room.java`
- [X] T012 Update Flutter hand/action/result model primitives for hand identity, action version, and typed rejection codes in `mobile/lib/src/models/table_state.dart`

**Checkpoint**: Shared command and snapshot vocabulary exists; room mutations can be made atomic.

---

## Phase 3: User Story 1 - Complete a Hand (Priority: P1) ðŸŽ¯ MVP

**Goal**: A host starts a valid hand, players progress automatically through every street, and the server settles a fold win or showdown exactly once with a clear result.

**Independent Test**: Seat two funded players, start a hand, submit legal actions through river, and verify positions, board progression, correct winner/tie awards, zero settled pot, and conserved chips; repeat with a fold win.

### Tests for User Story 1

- [X] T013 [P] [US1] Add failing start, blind eligibility, dealer rotation, and heads-up order tests in `server/src/test/java/com/whosthepot/room/RoomDealerButtonTests.java`
- [X] T014 [P] [US1] Add failing automatic street, fold-win, completed-hand immutability, and chip-conservation tests in `server/src/test/java/com/whosthepot/game/HandStateBettingTests.java`
- [X] T015 [P] [US1] Add deterministic ranking-category, tied-pot, odd-chip, award-once, and showdown-result tests, including a reproducible matrix of at least 100 representative completed hands, in `server/src/test/java/com/whosthepot/game/HandStateShowdownTests.java`
- [X] T016 [P] [US1] Add failing host start and complete-hand REST journey tests in `server/src/test/java/com/whosthepot/room/RoomControllerHandContractTests.java`
- [X] T017 [P] [US1] Add failing table board, turn, pot, and completed-result widget tests in `mobile/test/table_display_screen_test.dart`

### Implementation for User Story 1

- [X] T018 [US1] Filter eligible seats, assign dealer/blinds including heads-up, post full blinds, and create a unique hand in `server/src/main/java/com/whosthepot/room/Room.java`
- [X] T019 [US1] Enforce full no-limit bet/raise increments, round completion, and automatic flop/turn/river progression in `server/src/main/java/com/whosthepot/game/HandState.java`
- [X] T020 [US1] Settle fold wins and showdown ties with deterministic clockwise odd chips, immutable award details, and chip conservation in `server/src/main/java/com/whosthepot/game/HandState.java`
- [X] T021 [US1] Add completion reason, per-winner awards, showdown descriptions, and authorized revealed hands in `server/src/main/java/com/whosthepot/game/HandResult.java`
- [X] T022 [US1] Remove public manual street advancement and return the versioned accepted-start/action contract in `server/src/main/java/com/whosthepot/room/RoomController.java`
- [X] T023 [US1] Coordinate authoritative start/action settlement and post-commit broadcasting in `server/src/main/java/com/whosthepot/room/RoomService.java`
- [X] T024 [US1] Parse positions, board, actor, action version, awards, and showdown result in `mobile/lib/src/models/table_state.dart`
- [X] T025 [US1] Render blinds, dealer, board, pot, current actor, and clear fold/showdown/tie results in `mobile/lib/src/features/table/table_display_screen.dart`

**Checkpoint**: One complete hand is implemented. This checkpoint is satisfied only after T013-T017 pass and the independent test is recorded.

---

## Phase 4: User Story 2 - Act Legally in Turn (Priority: P2)

**Goal**: A participant sees server-authorized choices and every legal action applies once, while illegal, out-of-turn, stale, duplicate, and concurrent commands are rejected without mutation.

**Independent Test**: Exercise every action type and wager boundary, then replay, reorder, race, and alter commands; accepted actions advance once and every rejected attempt leaves a byte-equivalent authoritative snapshot and equal chip total.

### Tests for User Story 2

- [X] T026 [P] [US2] Add failing legal-action-set, minimum full raise, unaffordable action, and no-all-in tests in `server/src/test/java/com/whosthepot/game/HandStateBettingTests.java`
- [X] T027 [P] [US2] Add failing stale, duplicate, prior-hand, out-of-turn, and structured rejection contract tests in `server/src/test/java/com/whosthepot/room/RoomControllerHandContractTests.java`
- [X] T028 [P] [US2] Add failing concurrent same-version action and rejected-state immutability tests in `server/src/test/java/com/whosthepot/room/RoomAdministratorTests.java`
- [X] T029 [P] [US2] Add failing controller legal-control, wager-bound, stale-disable, and rejection-feedback widget tests in `mobile/test/player_controller_screen_test.dart`

### Implementation for User Story 2

- [X] T030 [US2] Derive the current actor's exact fold/check/call/bet/raise opportunity and wager targets in `server/src/main/java/com/whosthepot/game/HandState.java`
- [X] T031 [US2] Validate hand ID, version, actor, offered action, and amount before any mutation in `server/src/main/java/com/whosthepot/room/Room.java`
- [X] T032 [US2] Return stable rejection codes and current hand/version hints while emitting no broadcast for rejected commands in `server/src/main/java/com/whosthepot/room/RoomService.java`
- [X] T033 [US2] Send `handId`, `actionVersion`, action type, and target amount and parse structured rejections in `mobile/lib/src/network/api_client.dart`
- [X] T034 [US2] Parse only the recipient's server-described action opportunity in `mobile/lib/src/models/private_player_state.dart`
- [X] T035 [US2] Render only offered controls, enforce displayed wager bounds, disable submitted/stale controls, and show rejection feedback in `mobile/lib/src/features/player/player_controller_screen.dart`

**Checkpoint**: Legal turn-taking and rejection handling are implemented. This checkpoint is satisfied only after T026-T029 pass, including concurrent and immutable-rejection coverage.

---

## Phase 5: User Story 3 - Preserve Private Cards (Priority: P3)

**Goal**: The table receives public state only; each participant receives only their own cards; showdown reveals only authorized non-folded evidence and fold wins reveal none.

**Independent Test**: Subscribe one table and multiple player clients throughout active play, fold settlement, and showdown; inspect every payload and log capture for unauthorized card identities.

### Tests for User Story 3

- [X] T036 [P] [US3] Add failing public/private DTO serialization and fold/showdown reveal tests in `server/src/test/java/com/whosthepot/game/RoomEventBroadcasterPrivacyTests.java`
- [X] T037 [P] [US3] Add failing subscription routing, late-subscriber snapshot, and cross-player isolation tests in `server/src/test/java/com/whosthepot/game/GameSocketContractTests.java`
- [X] T038 [P] [US3] Add failing Flutter public/private payload parsing and unknown-field privacy regression tests in `mobile/test/game_state_privacy_test.dart`

### Implementation for User Story 3

- [X] T039 [P] [US3] Define the public projection without live hole-card fields and with showdown-only result evidence in `server/src/main/java/com/whosthepot/game/PublicTableState.java`
- [X] T040 [P] [US3] Define the recipient-only projection with own hole cards and own action opportunity in `server/src/main/java/com/whosthepot/game/PrivatePlayerState.java`
- [X] T041 [US3] Build separate public and per-player snapshots without logging card-bearing DTOs in `server/src/main/java/com/whosthepot/game/HandState.java`
- [X] T042 [US3] Route table snapshots only to table subscribers and private snapshots only to matching room/player subscribers in `server/src/main/java/com/whosthepot/game/RoomEventBroadcaster.java`
- [X] T043 [US3] Send the latest authorized audience-specific snapshot on subscription in `server/src/main/java/com/whosthepot/game/GameSocketHandler.java`
- [X] T044 [US3] Parse authoritative snapshots by hand/version and discard older arrivals in `mobile/lib/src/network/live_game_client.dart`
- [X] T045 [US3] Keep hole-card rendering exclusive to the player controller and render showdown evidence only from public results in `mobile/lib/src/features/player/player_controller_screen.dart`

**Checkpoint**: Audience-specific privacy behavior is implemented. This checkpoint is satisfied only after T036-T038 pass, including transport routing and cross-player isolation.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Verify contracts, usability, performance, and the complete delivery boundary.

- [X] T046 [P] Update backend gameplay and no-all-in contract documentation in `server/server-readme.md`
- [X] T047 [P] Update table/controller hand-flow and rejection guidance in `mobile/mobile-app-readme.md`
- [X] T048 [P] Add an end-to-end multi-client hand latency test in `server/src/test/java/com/whosthepot/game/CompleteHandIntegrationTests.java` that measures at least 100 accepted and rejected actions with one table subscriber and 2-10 player subscribers on the local test host; measure from command submission until the submitting client receives either the resulting authoritative snapshot or structured rejection, and assert that at least 95% complete within 2,000 ms
- [X] T049 Audit all hand logs and error responses for private cards or sensitive DTO serialization in `server/src/main/java/com/whosthepot/game/RoomEventBroadcaster.java`
- [X] T050 Run every currently executable command and scenario in `specs/001-play-holdem-hand/quickstart.md`, recording completed evidence, environmental blockers, and remaining failures without treating blocked validation as passing
- [ ] T051 Conduct a moderated usability evaluation with at least 10 first-time participants using `specs/001-play-holdem-hand/quickstart.md`; record whether each participant can identify the current actor, required action, and winner without assistance, and require at least 90% success
- [ ] T052 Rerun all server and Flutter validation commands plus the complete manual quickstart after T003-T048 and T051 pass; record final passing evidence in `specs/001-play-holdem-hand/quickstart.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: Starts immediately.
- **Foundational (Phase 2)**: Depends on Setup and blocks story implementation.
- **User Story 1 (Phase 3)**: Depends on Foundational and produces the complete-hand MVP.
- **User Story 2 (Phase 4)**: Depends on Foundational types and integrates with US1's hand transitions; implement after US1 for lowest rework.
- **User Story 3 (Phase 5)**: Depends on Foundational projections and requires the US1 result plus US2 opportunity shapes for full payload validation; its DTO work can begin after Foundational.
- **Polish (Phase 6)**: Depends on all stories selected for delivery.

### User Story Dependency Graph

```text
Setup â†’ Foundation â†’ US1 (complete hand) â†’ US2 (robust actions) â”€â”
                     â””â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â†’ US3 (privacy) â†â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”˜
                                       â†“
                                     Polish
```

### Within Each User Story

- Write story tests first and confirm they fail for the intended missing behavior.
- Complete domain/value types before orchestration and endpoints.
- Complete server contracts before Flutter integration.
- Run the story's independent test before proceeding to its checkpoint.

### Parallel Opportunities

- T002-T004 can run in parallel after T001 begins because they cover separate baseline/test files.
- T005-T008 and T012 can run in parallel; T009-T011 then integrate their shared types.
- US1 test tasks T013-T017 can run in parallel before implementation.
- US2 test tasks T026-T029 can run in parallel before implementation.
- US3 test tasks T036-T038 can run in parallel; T039 and T040 can also run in parallel.
- Documentation T046-T047 and integration test T048 can run in parallel after story completion.

## Parallel Example: User Story 1

```text
Task T013: Add blind eligibility and heads-up tests in RoomDealerButtonTests.java
Task T014: Add progression and conservation tests in HandStateBettingTests.java
Task T015: Add showdown, tie, and odd-chip tests in HandStateShowdownTests.java
Task T016: Add complete-hand REST contract tests in RoomControllerHandContractTests.java
Task T017: Add public table widget tests in table_display_screen_test.dart
```

## Parallel Example: User Story 2

```text
Task T026: Add legal action and wager-bound tests in HandStateBettingTests.java
Task T027: Add stale and duplicate REST tests in RoomControllerHandContractTests.java
Task T028: Add concurrent mutation tests in RoomAdministratorTests.java
Task T029: Add controller action/rejection widget tests in player_controller_screen_test.dart
```

## Parallel Example: User Story 3

```text
Task T036: Add DTO privacy tests in RoomEventBroadcasterPrivacyTests.java
Task T037: Add WebSocket routing tests in GameSocketContractTests.java
Task T038: Add Flutter parsing privacy tests in game_state_privacy_test.dart
```

## Implementation Strategy

### MVP First (User Story 1)

1. Complete Setup and Foundational phases.
2. Complete US1 tests and implementation.
3. Validate a full heads-up and multi-player hand plus a fold-win hand.
4. Demonstrate the settled result before adding adversarial action handling and full transport privacy hardening.

### Incremental Delivery

1. **Foundation**: Versioned, atomic server command model.
2. **US1 MVP**: Complete and settle one hand correctly.
3. **US2**: Make action legality and stale/duplicate rejection explicit and client-visible.
4. **US3**: Lock down audience-specific serialization, routing, and UI rendering.
5. **Polish**: Run full quickstart, privacy audit, and latency-oriented integration coverage.

### Parallel Team Strategy

After Foundation, one contributor can prepare US1 domain tests, another can prepare client/result tests, and another can prepare privacy contract tests. Changes to `HandState.java`, `Room.java`, and `player_controller_screen.dart` should be sequenced to avoid overlapping edits.

## Notes

- `[P]` indicates a genuine different-file opportunity, not merely conceptual independence.
- Existing game files are extended deliberately; do not replace unrelated user changes.
- Tests must fail for the intended reason before their implementation task begins.
- Manual deal endpoints are removed from the public flow because clients must not advance authoritative game state.
- Do not expand scope into all-ins, side pots, persistence, reconnection, accounts, tournaments, or real money.

## Phase 7: Convergence

- [X] T053 Implement availability-aware, assigned-blind eligibility—including exact small- and big-blind stack boundaries—and regression tests in `server/src/main/java/com/whosthepot/room/PlayerSeat.java`, `server/src/main/java/com/whosthepot/room/Room.java`, and `server/src/test/java/com/whosthepot/room/RoomDealerButtonTests.java` per FR-002 and US1/AC1 (partial)
- [X] T054 Replace generic/message-derived REST hand failures with stable contract rejection codes and immutable-state tests in `server/src/main/java/com/whosthepot/room/Room.java`, `server/src/main/java/com/whosthepot/room/RoomService.java`, `server/src/main/java/com/whosthepot/room/RoomExceptionHandler.java`, and `server/src/test/java/com/whosthepot/room/RoomControllerHandContractTests.java` per FR-011 and `contracts/rest-api.yaml` (partial)
- [X] T055 Publish, parse, render, and test explicit dealer, small-blind, and big-blind position identifiers in `server/src/main/java/com/whosthepot/game/PublicTableState.java`, `server/src/main/java/com/whosthepot/game/HandState.java`, `mobile/lib/src/models/table_state.dart`, `mobile/lib/src/features/table/table_display_screen.dart`, and `mobile/test/table_display_screen_test.dart` per FR-006 and `contracts/websocket-events.md` (partial)
- [X] T056 Add typed Flutter hand-result models and render/test per-winner awards plus authorized showdown descriptions in `mobile/lib/src/models/table_state.dart`, `mobile/lib/src/features/table/table_display_screen.dart`, and `mobile/test/table_display_screen_test.dart` per FR-018 (partial)
- [X] T057 Prevent delayed snapshots from retired hand IDs from replacing newer table or player state, with regression tests in `mobile/lib/src/network/live_game_client.dart` and `mobile/test/game_state_privacy_test.dart` per `contracts/websocket-events.md` ordering rules and T044 (partial)
- [X] T058 Add stable `INVALID_SUBSCRIPTION` codes to WebSocket errors and verify their payload contract in `server/src/main/java/com/whosthepot/game/RoomEventBroadcaster.java`, `server/src/main/java/com/whosthepot/game/GameSocketHandler.java`, and `server/src/test/java/com/whosthepot/game/GameSocketContractTests.java` per `contracts/websocket-events.md` (contradicts)
- [X] T059 Correct the player controller's aggressive-action label and submitted action to derive from the offered `BET` or `RAISE` action rather than the call amount, and add regression coverage for the big blind's check-or-raise pre-flop opportunity in `mobile/lib/src/features/player/player_controller_screen.dart` and `mobile/test/player_controller_screen_test.dart` per FR-021 and US2/AC5

## Phase 8: Convergence

- [X] T060 Derive the player controller's aggressive-action label and submitted command from the offered `BET` or `RAISE` action, and add a regression test for the big blind's pre-flop `CHECK` plus `RAISE` opportunity in `mobile/lib/src/features/player/player_controller_screen.dart` and `mobile/test/player_controller_screen_test.dart` per FR-021 and US2/AC5 (contradicts)

## Phase 9: Convergence

- [X] T061 Make the current actor the dominant, explicitly labeled turn state on both the public table and acting player's private controller, with widget tests covering active and waiting states in `mobile/lib/src/features/table/table_display_screen.dart`, `mobile/lib/src/features/player/player_controller_screen.dart`, `mobile/test/table_display_screen_test.dart`, and `mobile/test/player_controller_screen_test.dart` per FR-006 and SC-006 (partial)
- [X] T062 Increase public-display hierarchy and across-table readability by prioritizing the pot and community board over street, blinds, and betting context while preserving the sparse list-based layout, with responsive widget coverage in `mobile/lib/src/features/table/table_display_screen.dart` and `mobile/test/table_display_screen_test.dart` per FR-006 and SC-006 (partial)
- [X] T063 Replace badge-heavy player-row presentation with compact, accessible dealer/blind role indicators and describe posted or voluntary chips using neutral commitment wording, with widget coverage in `mobile/lib/src/features/table/table_display_screen.dart` and `mobile/test/table_display_screen_test.dart` per FR-006 and SC-006 (partial)
