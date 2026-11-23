# Tasks: Mobile Device Access

**Input**: Design documents from `/specs/002-mobile-device-access/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: Required by the project constitution for endpoint derivation, persistence, diagnostics, privacy boundaries, mobile layouts, and unchanged gameplay behavior. Automated tests precede their corresponding implementation tasks. Physical-device criteria remain explicit evidence tasks.

**Organization**: Tasks are grouped by user story so Android is independently deliverable before Apple and diagnostic increments.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel because it changes different files and has no dependency on an incomplete task in the same phase.
- **[Story]**: Maps the task to User Story 1, 2, or 3.
- Every task names an exact file or directory path.
- A checked implementation task records that its described output exists; physical-device success is recorded only by its dedicated validation task.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Establish a clean baseline, platform shells, dependency, and evidence structure.

- [X] T001 Run the existing Maven suite plus Flutter formatting, analysis, and tests; record baseline results and environmental blockers in `specs/002-mobile-device-access/quickstart.md`
- [X] T002 On Windows, pin Flutter 3.38.5 stable at framework revision `f6ff1529fd6d8af5f706051d9251ac9231c83407`, generate Android/iOS shells without replacing existing Dart or Windows files, retain the generated Android API 24 and iOS/iPadOS 13.0 floors unless dependencies require a documented increase, and record effective settings in `mobile/android/app/build.gradle.kts`, `mobile/ios/Runner.xcodeproj/project.pbxproj`, and `specs/002-mobile-device-access/validation/clean-checkout.md`
- [X] T003 Add the compatible `shared_preferences` dependency and resolve the lockfile in `mobile/pubspec.yaml` and `mobile/pubspec.lock`
- [X] T004 [P] Create Android, Apple, mixed-platform, and clean-checkout validation templates that record Flutter/framework/Dart versions, effective minimum OS versions, host tools, device/OS, debug artifact, timed fresh-install setup, layout-matrix evidence, privacy observations, and outcomes in `specs/002-mobile-device-access/validation/android.md`, `specs/002-mobile-device-access/validation/apple.md`, `specs/002-mobile-device-access/validation/mixed-platform.md`, and `specs/002-mobile-device-access/validation/clean-checkout.md`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Build and verify the shared connection vocabulary, persistence boundary, endpoint injection, and compatibility contract required by every platform.

**⚠️ CRITICAL**: No user-story implementation begins until this phase is complete.

- [X] T005 [P] Add failing normalization, validation, loopback-guidance, HTTP-to-WebSocket derivation, debug-allowed cleartext, and non-debug HTTPS/WSS enforcement tests in `mobile/test/connection_profile_test.dart` and `mobile/test/transport_policy_test.dart`
- [X] T006 Implement the immutable backend profile and diagnostic value types plus injectable debug-aware transport policy in `mobile/lib/src/models/connection_profile.dart` and `mobile/lib/src/network/transport_policy.dart`
- [X] T007 [P] Add failing save-only-after-success, load, replace, and reset repository tests in `mobile/test/connection_profile_repository_test.dart`
- [X] T008 Implement the preferences-backed profile repository with an injectable in-memory test seam in `mobile/lib/src/network/connection_profile_repository.dart`
- [X] T009 [P] Add failing tests proving REST and WebSocket clients use endpoints from the same injected profile and retain existing audience separation in `mobile/test/configured_clients_test.dart`
- [X] T010 Remove physical-flow loopback defaults, accept injected profile-derived endpoints, and reject HTTP/derived WS before I/O when the injected transport policy disables development cleartext in `mobile/lib/src/network/api_client.dart` and `mobile/lib/src/network/live_game_client.dart`
- [X] T011 Add an exact, privacy-safe `GET /api/health` compatibility contract test in `server/src/test/java/com/whosthepot/room/RoomControllerHealthContractTests.java`
- [X] T012 Define the shared connection session/controller interface for setup state and configured client creation in `mobile/lib/src/network/connection_service.dart`

**Checkpoint**: One profile can safely drive every transport, be persisted without secrets, and validate against a stable backend contract.

---

## Phase 3: User Story 1 - Play from Android Devices (Priority: P1) 🎯 MVP

**Goal**: Install Android development builds, connect them to a LAN backend, retain the validated origin, and complete a privacy-correct hand.

**Independent Test**: Install on at least two physical Android devices, configure one LAN backend, create/join a room, restart to verify persistence, and complete a hand with correct public/private views.

### Tests for User Story 1

- [X] T013 [P] [US1] Add failing compatible-health, five-second timeout, successful persistence, configured-client creation, and `kDebugMode`-derived transport-policy wiring tests in `mobile/test/connection_service_test.dart`
- [X] T014 [P] [US1] Add failing setup-gate, edit/test/save/reset, loopback-warning, and successful-home-navigation widget tests in `mobile/test/connection_setup_screen_test.dart`
- [X] T015 [P] [US1] Add Android setup, table-display, and player-controller widget coverage at representative phone/tablet sizes in portrait/landscape with safe areas at 100% and 200% text scale in `mobile/test/mobile_layout_test.dart`

### Implementation for User Story 1

- [X] T016 [US1] Implement health probing, five-second timeout, successful-profile persistence, and configured REST/WebSocket client creation in `mobile/lib/src/network/connection_service.dart`
- [X] T017 [US1] Implement the backend address editor, validation state, connection test, save/reset controls, and physical-device loopback guidance in `mobile/lib/src/features/connection/connection_setup_screen.dart`
- [X] T018 [US1] Gate room actions on a compatible profile and expose connection settings from the home flow in `mobile/lib/src/app.dart`
- [X] T019 [US1] Wire table and player flows to the configured clients without changing authoritative gameplay or private-view routing in `mobile/lib/src/features/table/table_display_screen.dart` and `mobile/lib/src/features/player/player_controller_screen.dart`
- [X] T020 [US1] Declare Android internet access and an explicit cleartext-denied default in `mobile/android/app/src/main/AndroidManifest.xml`, enable cleartext only through `mobile/android/app/src/debug/AndroidManifest.xml` and `mobile/android/app/src/debug/res/xml/network_security_config.xml`, and verify merged Debug permits it while merged Release denies it
- [X] T021 [US1] Document the LAN bind override, private-profile Windows Firewall scope, LAN address discovery, and health verification in `server/server-readme.md`
- [X] T022 [US1] Produce a successful Android debug artifact with `flutter build apk --debug` and record its path, Flutter/framework/Dart versions, effective API 24-or-documented-higher minimum, compile/target SDKs, and host toolchain evidence in `specs/002-mobile-device-access/validation/android.md`
- [ ] T023 [US1] Install and exercise table/player modes on at least two physical Android devices, verify restart persistence and pre-showdown privacy, and have an unfamiliar tester complete the fresh-install instructions-to-home flow within two minutes, recording device/OS, timing, and outcomes in `specs/002-mobile-device-access/validation/android.md`

**Checkpoint**: Android is independently installable and playable against a same-network backend.

---

## Phase 4: User Story 2 - Play from Apple Devices (Priority: P2)

**Goal**: Install the same shared application on Apple devices and complete Apple-only and mixed-platform hands from the Mac Mini toolchain.

**Independent Test**: Build and development-sign on the Mac Mini, install on a physical Apple device, connect without source edits, and complete a mixed Android/Apple hand with identical state and privacy.

### Tests for User Story 2

- [X] T024 [P] [US2] Extend shared setup, table-display, and player-controller widget coverage with representative iPhone/iPad sizes in portrait/landscape with safe areas at 100% and 200% text scale in `mobile/test/mobile_layout_test.dart`
- [X] T025 [P] [US2] Add a platform-agnostic mixed-client contract test proving configured REST/WebSocket flows preserve action versions and audience privacy in `mobile/test/mixed_platform_contract_test.dart`

### Implementation for User Story 2

- [X] T026 [US2] Add Apple local-network usage text without Bonjour discovery or ATS exceptions in `mobile/ios/Runner/Info.plist`, create the debug-only ATS allowance in `mobile/ios/Runner/Info-Debug.plist`, and point only Debug—not Profile/Release—at it in `mobile/ios/Runner.xcodeproj/project.pbxproj`
- [X] T027 [US2] Document pinning the Mac Mini to Flutter 3.38.5 revision `f6ff1529fd6d8af5f706051d9251ac9231c83407`, Xcode prerequisites, team selection, development signing, install/run commands, and permission prompts in `mobile/mobile-app-readme.md`
- [ ] T028 [US2] On the Mac Mini, pin and verify the planned Flutter revision, confirm Debug/Release/Profile `INFOPLIST_FILE` settings plus source/processed plist transport keys, produce a successful unsigned iOS Debug compilation, and record Flutter/framework/Dart, Xcode, effective iOS 13.0-or-documented-higher floor, transport-boundary, and artifact evidence in `specs/002-mobile-device-access/validation/apple.md`
- [ ] T029 [US2] Development-sign, install, and exercise both modes on physical Apple hardware, verify restart persistence and privacy, and have an unfamiliar tester complete the fresh-install instructions-to-home flow within two minutes, recording device/OS, timing, and outcomes in `specs/002-mobile-device-access/validation/apple.md`
- [ ] T030 [US2] Complete and record one Apple-only hand plus mixed Android/Apple fold-win and showdown hands with matching versions, actors, boards, awards, and private-card boundaries in `specs/002-mobile-device-access/validation/mixed-platform.md`

**Checkpoint**: Apple and mixed-platform development builds work without platform-specific game-state divergence.

---

## Phase 5: User Story 3 - Diagnose Local Connection Problems (Priority: P3)

**Goal**: Replace raw network failures with actionable, privacy-safe setup and disconnection states.

**Independent Test**: Exercise malformed, unreachable, incompatible, timed-out, and interrupted connections and verify each produces the contracted recovery path without raw bodies, stack traces, or private state.

### Tests for User Story 3

- [X] T031 [P] [US3] Add failing classification tests for malformed origins, transport failures, timeouts, non-success statuses, malformed health bodies, and incompatible services in `mobile/test/connection_diagnostic_test.dart`
- [X] T032 [P] [US3] Add failing widget tests for retry/edit recovery and privacy-safe diagnostic copy in `mobile/test/connection_setup_screen_test.dart`
- [X] T033 [P] [US3] Add failing table/player tests for interrupted live streams preserving the last authoritative state and exposing connection settings without local progression in `mobile/test/disconnected_game_screen_test.dart`

### Implementation for User Story 3

- [X] T034 [US3] Implement the contracted diagnostic taxonomy and sanitized failure mapping in `mobile/lib/src/models/connection_profile.dart` and `mobile/lib/src/network/connection_service.dart`
- [X] T035 [US3] Render actionable invalid, unreachable, incompatible, retry, and edit states without raw exceptions in `mobile/lib/src/features/connection/connection_setup_screen.dart`
- [X] T036 [US3] Preserve last authoritative snapshots and provide disconnected/settings actions when live streams end in `mobile/lib/src/features/table/table_display_screen.dart` and `mobile/lib/src/features/player/player_controller_screen.dart`
- [X] T037 [US3] Audit diagnostic, REST, and WebSocket failure surfaces for response bodies, private cards, credentials, and stack traces in `mobile/lib/src/network/` and `mobile/lib/src/features/`

**Checkpoint**: Common local-network setup and interruption failures are actionable and privacy-safe.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Validate the complete delivery boundary and document reproducible environments without claiming unavailable physical evidence.

- [X] T038 [P] Update Android/iOS setup, pinned Flutter revision and generated OS floors, debug-only cleartext boundary, release HTTPS/WSS requirement, address persistence, and troubleshooting guidance in `README.md` and `mobile/mobile-app-readme.md`
- [X] T039 Run Flutter formatting, analysis, all tests including the full clarified layout matrix and debug/non-debug transport-policy cases, inspect Android Debug/Release merged manifests, build the Android debug artifact, and run the Maven suite; record exact passing or blocked evidence in `specs/002-mobile-device-access/quickstart.md`
- [ ] T040 Reproduce Android setup from a clean Windows checkout and Apple setup from a clean Mac Mini checkout with the same pinned Flutter revision and no source edits, confirming generated minimum OS versions and Debug-versus-Release/Profile transport separation while recording commands, blockers, and outcomes in `specs/002-mobile-device-access/validation/clean-checkout.md`
- [ ] T041 Rerun the full `specs/002-mobile-device-access/quickstart.md`, verify SC-001 through SC-008 including two-minute unfamiliar-tester setup and the complete layout matrix, confirm Android merged Release configuration and Apple Release/Profile plist inputs lack development cleartext exceptions, and leave any unmet criterion explicitly open

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: Starts immediately.
- **Foundational (Phase 2)**: Depends on Setup and blocks every user story.
- **US1 Android (Phase 3)**: Depends on Foundational and is the independently deliverable MVP.
- **US2 Apple (Phase 4)**: Depends on Foundational shared behavior; physical mixed-platform T030 additionally depends on Android physical validation T023.
- **US3 Diagnostics (Phase 5)**: Depends on Foundational and may proceed alongside platform-specific work after the core setup flow exists.
- **Polish (Phase 6)**: Depends on the selected stories; final SC verification requires all platform evidence tasks.

### User Story Dependency Graph

```text
Setup -> Foundation -> US1 Android MVP ---------> Mixed-platform evidence
                   \-> US2 Apple ---------------/
                   \-> US3 Diagnostics
                                \-> Final validation
```

### Within Each User Story

- Write tests first and confirm they fail for the intended missing behavior.
- Models and repositories precede services; services precede setup UI and application wiring.
- Shared configured clients precede platform build validation.
- Automated checks precede build tasks; build tasks precede physical installation tasks.
- Record environmental blockers as blocked evidence, never as passing physical validation.

### Parallel Opportunities

- T004 can run alongside T002-T003.
- Foundational tests T005, T007, T009, and T011 touch separate files and can be prepared in parallel.
- US1 tests T013-T015 can run in parallel before shared implementation.
- US2 tests T024-T025 can run in parallel; Apple documentation T027 can proceed while native configuration is prepared.
- US3 tests T031-T033 can run in parallel and can begin after Foundation while Apple physical validation is pending.
- Cross-platform documentation T038 can proceed alongside final automated validation preparation.

## Parallel Example: User Story 1

```text
Task T013: Add connection-service health and persistence tests.
Task T014: Add setup-gate and connection-screen widget tests.
Task T015: Add Android phone/tablet layout tests.
```

## Parallel Example: User Story 2

```text
Task T024: Add iPhone/iPad layout and text-scale tests.
Task T025: Add configured mixed-client contract tests.
Task T027: Document Mac Mini signing and install workflow.
```

## Parallel Example: User Story 3

```text
Task T031: Add diagnostic classification tests.
Task T032: Add recovery-copy widget tests.
Task T033: Add interrupted-stream state-preservation tests.
```

## Implementation Strategy

### MVP First: Android

1. Complete Setup and Foundational phases.
2. Complete US1 automated tests and shared implementation.
3. Build the Android debug artifact.
4. Stop and validate on physical Android devices before treating the MVP as delivered.

### Incremental Delivery

1. Shared profile, persistence, compatibility, and endpoint injection.
2. Android setup UI, LAN policy, build, and physical evidence.
3. Apple platform configuration, Mac Mini build/signing, and physical evidence.
4. Comprehensive diagnostics and interrupted-stream behavior.
5. Mixed-platform and clean-checkout validation.

### Parallel Team Strategy

After Foundation, one contributor can finish Android, another can prepare Apple configuration/documentation, and another can implement diagnostic tests. Physical evidence stays assigned to the environment that can actually produce it.

## Notes

- `[P]` marks genuine different-file opportunities.
- Generated platform shells must not overwrite existing Dart or Windows work.
- Development cleartext exceptions must not silently weaken release configuration.
- Never commit signing credentials, device identifiers that are sensitive, or firewall rules broader than the trusted private profile.
- Automatic discovery, reconnection, internet hosting, store publication, and TLS production deployment remain out of scope.

## Phase 7: Convergence

- [X] T042 Validate explicit backend ports are within 1-65535 in `mobile/lib/src/models/connection_profile.dart`, and add unit and diagnostic tests proving ports 0 and 65536 are rejected before network I/O while boundary ports remain valid, per FR-004/SC-005 (partial)
- [X] T043 Add app/widget tests that save a compatible origin, recreate and initialize the connection session from the same store, confirm the saved origin remains editable, replace it, then reset it and verify persistence is cleared and room actions return behind the setup gate, per FR-005/T014 (partial)
- [X] T044 Add a default-wiring regression test asserting `ConnectionService` uses a five-second timeout and a `kDebugMode`-derived transport policy while retaining injected secure-policy coverage for non-debug behavior, per T013 and plan: compatibility and diagnostics (partial)
