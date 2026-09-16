# Feature Specification: Mobile Device Access

**Feature Branch**: `002-mobile-device-access`

**Created**: 2026-08-25

**Status**: Draft

**Input**: User description: "Make Who's the Pot installable and usable on Android and iOS devices connected to the same local network as the backend. Deliver Android first while keeping shared networking and application behavior portable to iOS. Use a Windows development machine for Android validation and a Mac Mini for iOS validation. Replace hardcoded localhost endpoints with configurable or discoverable backend addressing, add platform networking permissions, connection diagnostics, mobile build configuration, and physical-device validation. Distribution-store release is out of scope for the first milestone."

## Clarifications

### Session 2026-08-26

- Q: How should the two-minute first-time setup requirement be measured? → A: On a fresh install, an unfamiliar tester starts the timer when opening the project instructions and stops after the application successfully tests the backend and displays the home choices; perform this once on Android and once on Apple.
- Q: Which mobile layout combinations must pass automated tests without clipping or unsafe-area overlap? → A: Test table-display and player-controller modes on representative phone and tablet sizes, in portrait and landscape, at 100% and 200% text scale on Android and Apple.
- Q: Which operating-system versions should count as supported for this milestone? → A: Use the installed stable Flutter SDK's generated minimum Android and Apple versions; physically test one currently supported OS version per platform family and record the exact SDK, minimum OS, device, and device OS versions.
- Q: How should the existing two-second responsiveness target for room commands and live updates be verified? → A: Remove the two-second gameplay responsiveness target because formal gameplay latency validation is outside this milestone; retain the five-second connection-test timeout.
- Q: Should unencrypted local HTTP and WebSocket access be permitted only in debug builds, with release builds retaining normal secure-transport defaults? → A: Allow local HTTP and WebSocket connections only through debug-build exceptions; release builds must retain secure transport defaults and must not contain those development cleartext exceptions.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play from Android Devices (Priority: P1)

As a host or participant, I can install the application on an Android device, connect it to a backend on the same local network, and use either table-display or player-controller mode for a complete hand.

**Why this priority**: Android can be built and tested from the current primary development environment, making it the fastest path to genuine phone-based play.

**Independent Test**: Install the application on at least two Android devices, configure both for one reachable backend, create and join a room, and complete a hand while verifying public/private view separation.

**Acceptance Scenarios**:

1. **Given** an Android device and a reachable backend on the same local network, **When** the user supplies the backend address and tests the connection, **Then** the application confirms connectivity and allows table or player mode to continue.
2. **Given** one Android device in table mode and another in player mode, **When** they create and join the same room, **Then** live room and hand updates reach both devices and each device shows only its authorized information.
3. **Given** an Android device with a previously successful backend configuration, **When** the application is restarted on the same network, **Then** the configuration remains available and can be changed before connecting.

---

### User Story 2 - Play from Apple Devices (Priority: P2)

As a host or participant, I can install the application on an iPhone or iPad, connect it to the same local backend, and participate interchangeably with Android devices.

**Why this priority**: Supporting Apple devices makes the same-room game practical for mixed-device groups, and access to a Mac Mini makes physical validation achievable.

**Independent Test**: Build and install the application from the Mac Mini onto an Apple device, connect it to the backend, and complete a mixed Apple/Android hand while verifying identical rules, privacy, and live updates.

**Acceptance Scenarios**:

1. **Given** an Apple device and a reachable backend on the same local network, **When** the user configures and tests the backend address, **Then** the application connects without requiring source-code changes.
2. **Given** a room containing Android and Apple devices, **When** participants play a complete hand, **Then** commands and live updates behave consistently across platforms.
3. **Given** a development-signed Apple build, **When** it is installed on a physical device from the Mac Mini, **Then** both table-display and player-controller modes can be exercised without a distribution-store release.

---

### User Story 3 - Diagnose Local Connection Problems (Priority: P3)

As a user setting up a game, I can understand and correct an unreachable or invalid backend connection without seeing a raw technical exception.

**Why this priority**: Local-network addressing, firewall rules, and device permissions are common setup failure points; actionable feedback prevents them from making the mobile build appear broken.

**Independent Test**: Attempt connections using malformed, unreachable, and reachable addresses and verify that each result clearly identifies the next useful action while exposing no private game data.

**Acceptance Scenarios**:

1. **Given** a malformed backend address, **When** the user tests it, **Then** the application rejects it before entering a room and explains the expected address format.
2. **Given** a well-formed but unreachable address, **When** connection fails, **Then** the application distinguishes network reachability failure from an invalid room or gameplay rejection and offers a retry or configuration change.
3. **Given** a connection that drops during play, **When** live updates stop, **Then** the affected device shows a clear disconnected state without revealing private data or locally advancing game state.

### Edge Cases

- A physical device treats its own loopback address as local to that device; the setup experience must prevent or clearly explain unusable loopback configuration for an external backend.
- The phone and backend may be on different Wi-Fi networks, a guest network may isolate devices, or a host firewall may block the configured port.
- The backend address or port may change between sessions.
- A configured address may pass basic validation but identify a service that is not a compatible Who's the Pot backend.
- A device may deny local-network access or lack the networking permission required by its platform.
- The application may move between foreground and background while a room or hand is active; reconnecting an interrupted session remains outside this feature unless already supported by the existing game scope.
- Mixed Android and Apple clients may have different display sizes, orientations, safe areas, and text scaling settings.
- Local unencrypted connectivity is permitted only through Android and Apple debug-build exceptions for trusted same-network testing; release builds must retain secure transport defaults and must not contain the development cleartext exceptions.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The product MUST provide installable development builds for Android phones and tablets at or above the installed stable Flutter SDK's generated Android minimum version.
- **FR-002**: The product MUST provide installable development builds for Apple phones and tablets at or above the installed stable Flutter SDK's generated Apple minimum version using the available Apple development environment.
- **FR-003**: A user MUST be able to configure the backend address without modifying or rebuilding application source code.
- **FR-004**: The application MUST validate the configured address and provide a connection test before room creation or joining.
- **FR-005**: A successfully used backend configuration MUST remain available across application restarts and MUST remain editable and resettable.
- **FR-006**: Android and Apple builds MUST request only the network access needed to reach and maintain communication with the configured backend; local HTTP and WebSocket exceptions MUST be limited to debug builds and MUST NOT weaken release-build secure transport defaults.
- **FR-007**: The backend deployment used for physical-device testing MUST be reachable by authorized devices on the same local network rather than only by the backend host itself.
- **FR-008**: Mobile clients MUST use the configured backend consistently for room commands and live game updates.
- **FR-009**: Connection failures MUST be presented as actionable states that distinguish malformed configuration, unreachable backend, incompatible service, and interrupted live updates where those conditions can be determined.
- **FR-010**: Connection and diagnostic messages MUST NOT contain private cards, secrets, or another player's private state.
- **FR-011**: Android and Apple clients MUST preserve the existing server-authoritative rules and the separation between public table state and recipient-only player state.
- **FR-012**: Both table-display and player-controller modes MUST remain usable on representative phone and tablet display sizes, in portrait and landscape orientations, within platform safe areas, and at both 100% and 200% text scale on Android and Apple.
- **FR-013**: A mixed-platform room MUST support the same create, join, start, act, live-update, and result flow as a single-platform room.
- **FR-014**: The project MUST document repeatable development-build, installation, backend-address, local-network, firewall, and physical-device validation steps for both platform families.
- **FR-015**: The first milestone MUST NOT require public-store publication, production certificates, public matchmaking, internet hosting, accounts, or changes to poker rules.
- **FR-016**: Android physical-device delivery MUST be independently completable before Apple physical-device delivery without introducing Android-only assumptions into shared behavior.

### Key Entities

- **Backend Connection Profile**: The user-editable address and last-known connection status used by all backend communication on one device.
- **Device Build**: An installable development artifact identified by platform family and build version.
- **Connection Diagnostic**: A privacy-safe outcome describing whether configuration is valid, the backend is reachable and compatible, or corrective action is required.
- **Physical-Device Validation Run**: Recorded evidence of platform, device, backend environment, tested modes, mixed-platform behavior, and pass/fail results.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A development build can be installed and launched successfully on at least one physical Android device and one physical Apple device.
- **SC-002**: On a fresh install for each supported platform family, an unfamiliar tester can start from the project instructions, configure and successfully test a reachable same-network backend, and reach the application's home choices within 2 minutes; time starts when the tester opens the instructions and ends when the home choices appear.
- **SC-003**: In 100% of tested Android-only, Apple-only, and mixed-platform rooms, devices complete room creation/joining and one full hand without platform-specific game-state divergence.
- **SC-004**: In 100% of pre-showdown physical-device checks, table devices receive no live hole cards and each player device receives only its own private cards.
- **SC-005**: All tested malformed and unreachable backend configurations produce an actionable message and recovery path instead of an unhandled exception.
- **SC-006**: After a successful configuration and application restart, the same backend can be selected and tested again without re-entering its address.
- **SC-007**: On Android and Apple, table-display and player-controller layouts complete automated checks on representative phone and tablet sizes in portrait and landscape at 100% and 200% text scale without clipped primary actions, unreadable game state, or unsafe-area overlap.
- **SC-008**: The documented setup can be reproduced from a clean checkout on the Windows Android environment and the Mac Mini Apple environment without undocumented source edits.

## Assumptions

- The backend continues to run on a trusted computer on the same private local network as the mobile devices.
- Users can obtain the backend computer's local-network address and can change a host firewall rule when following documented instructions.
- Manual address entry is an acceptable first-milestone default; automatic discovery may be considered during planning but is not required for success.
- Android validation is performed from the current Windows development environment; Apple validation is performed from the user's Mac Mini with an Apple device connected or registered for development.
- Development signing and direct device installation are sufficient for this milestone; public beta and store distribution are deferred.
- Existing room and hand behavior, in-memory backend state, and reconnection exclusions remain unchanged.
- Formal gameplay command and live-update latency validation is outside this milestone; the connection test must still resolve within the planned five-second timeout.
- Supporting a platform means the installed stable Flutter SDK's generated minimum OS version through the currently supported version used for physical validation, not every historical device or operating-system release. Validation evidence records the exact Flutter SDK, generated minimum OS versions, physical devices, and device OS versions.
