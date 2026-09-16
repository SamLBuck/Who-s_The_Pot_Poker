# Implementation Plan: Mobile Device Access

**Branch**: `002-mobile-device-access` | **Date**: 2026-08-25 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/002-mobile-device-access/spec.md`

## Summary

Turn the existing Flutter client into installable Android and iOS debug development builds that connect to the authoritative Spring Boot server over a trusted local network. Add one persisted, user-editable backend connection profile; derive both REST and WebSocket endpoints from it; validate compatibility through the existing health endpoint; expose privacy-safe connection diagnostics; enforce secure transport outside debug mode; generate and maintain Android/iOS platform shells; and validate Android first on Windows, followed by iOS and mixed-platform play from the Mac Mini.

## Technical Context

**Language/Version**: Dart SDK >=3.6.0 <4.0.0 with the repository's installed Flutter SDK; Java 21

**Primary Dependencies**: Flutter; `http` 1.2.2; `web_socket_channel` 3.0.1; `shared_preferences` for the non-secret connection profile; Spring Boot 3.4.4 Web and WebSocket

**Storage**: On-device key/value storage for one last-known-good backend origin; existing process-memory server state remains unchanged

**Testing**: Flutter unit/widget tests, including table/player layouts at representative phone/tablet sizes in portrait/landscape at 100%/200% text scale; Dart analysis; Android debug build and physical-device run from Windows; iOS debug development build and physical-device run from the Mac Mini; timed unfamiliar-tester setup on each platform; existing Maven server tests; documented mixed-device manual validation

**Target Platform**: Android phones/tablets and iPhone/iPad debug development builds on a trusted local network, from the installed stable Flutter SDK's generated minimum OS versions upward; Windows remains a development target

**Project Type**: Cross-platform mobile client plus existing web service

**Performance Goals**: Connection test resolves to success or an actionable failure within 5 seconds; formal gameplay command and live-update latency validation is outside this milestone

**Constraints**: Server-authoritative gameplay; no private-card leakage; Android-first independent delivery; no store publication; no automatic reconnection; local HTTP/WebSocket allowed only through debug-specific native configuration and an application transport guard; release/profile builds retain secure transport defaults and require HTTPS/WSS; public-network release remains out of scope

**Scale/Scope**: One configurable backend per device, one table display, 2-10 player controllers, representative Android and Apple physical devices, Android-only/Apple-only/mixed-platform validation

## Constitution Check

*GATE: Passed before Phase 0 research and re-checked after Phase 1 design.*

- **I. Server-Authoritative Game State — PASS**: Mobile selects transport endpoints and renders authoritative responses; it adds no client-side rules or transitions.
- **II. Private Information Isolation — PASS**: Existing public/private shapes and routing remain unchanged. Diagnostics contain only safe endpoint and status guidance.
- **III. Poker-Rule Correctness — PASS**: No poker behavior changes; mixed-platform acceptance reuses the authoritative server.
- **IV. Tests Protect Game Invariants — PASS**: Endpoint derivation, persistence, validation, error classification, UI layout, and privacy-safe diagnostics receive automated coverage; physical checks are recorded separately.
- **V. MVP Simplicity — PASS**: One manual profile and the existing health endpoint avoid discovery infrastructure, accounts, and internet hosting.
- **Technical/Product Constraints — PASS**: Flutter remains the client, Spring Boot remains authoritative, REST/WebSocket responsibilities stay separated, and no secrets are stored.
- **Post-design re-check — PASS**: The connection model, health contract, development-only platform exceptions, and validation guide preserve every gate.

## Project Structure

### Documentation (this feature)

```text
specs/002-mobile-device-access/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── connection-contract.md
└── tasks.md
```

### Source Code (repository root)

```text
server/
├── src/main/resources/application.yml  # port and documented LAN override
├── src/main/java/com/whosthepot/room/RoomController.java  # health probe
└── src/test/                           # health/game/privacy coverage

mobile/
├── android/                            # Android shell/network config
├── ios/                                # iOS shell/local-network declarations
├── windows/                            # retained desktop shell
├── lib/src/
│   ├── app.dart                        # setup gate and dependency wiring
│   ├── models/connection_profile.dart
│   ├── network/
│   │   ├── api_client.dart
│   │   ├── live_game_client.dart
│   │   └── connection_service.dart
│   └── features/connection/connection_setup_screen.dart
└── test/
    ├── connection_profile_test.dart
    ├── connection_setup_screen_test.dart
    ├── mobile_layout_test.dart
    └── existing gameplay/privacy tests
```

**Structure Decision**: Preserve the existing `server/` and `mobile/` split. Generate both platform shells with the same pinned stable Flutter revision and retain its generated OS floors. Keep endpoint logic and a debug-aware transport policy in shared Dart. Android isolates cleartext policy in its debug source set; Apple uses a distinct Debug Info.plist while Profile and Release retain the secure plist.

**Native Configuration Boundary**: Android `src/main` declares internet access and denies cleartext, while `src/debug` alone supplies the cleartext manifest overlay and network-security XML. Apple keeps local-network usage text in its normal plist, adds the ATS allowance only to `Runner/Info-Debug.plist`, and points only Debug build settings at that file. Shared Dart rejects HTTP/derived WS unless an injected policy enabled from `kDebugMode` permits development cleartext. Generated files must confirm Flutter 3.38.5's current effective floors (Android API 24 and iOS/iPadOS 13.0), or record and justify any dependency-driven increase.

## Complexity Tracking

No constitution violations require justification.
