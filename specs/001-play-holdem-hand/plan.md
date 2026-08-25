# Implementation Plan: Play One Texas Hold'em Hand

**Branch**: `001-play-holdem-hand` | **Date**: 2026-08-17 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-play-holdem-hand/spec.md`

## Summary

Complete one authoritative no-limit Texas Hold'em hand inside an existing in-memory private room. Extend the current Spring Boot game domain so the server owns eligibility, dealing, legal actions, action-version validation, automatic street progression, showdown, and chip settlement. Preserve separate public-table and private-player WebSocket projections, and update the Flutter table and controller modes to render results and submit only server-described actions.

## Technical Context

**Language/Version**: Java 21; Dart SDK >=3.6.0 <4.0.0

**Primary Dependencies**: Spring Boot 3.4.4 Web, WebSocket, Validation; Flutter, `http` 1.2.2, `web_socket_channel` 3.0.1

**Storage**: Existing process-memory room and hand state; no persistence

**Testing**: JUnit 5/Spring Boot Test; Flutter Test

**Target Platform**: Spring Boot HTTP/WebSocket server; Flutter mobile/table clients

**Project Type**: Mobile clients plus web service

**Performance Goals**: 95% of accepted actions, rejected actions, and resulting participant updates visible within 2 seconds under normal local-room use

**Constraints**: Server-authoritative state; no private-card leakage; chip conservation; deterministic action ordering; no all-ins or side pots; one active hand per room; no reconnection or persistence

**Scale/Scope**: One complete hand per existing private room, 2-10 seated players, one public table display and one controller per participant; existing room-local in-memory concurrency

## Constitution Check

*GATE: Passed before Phase 0 research and re-checked after Phase 1 design.*

- **I. Server-Authoritative Game State — PASS**: Cards, legal-action descriptions, turn/version checks, streets, evaluation, awards, and snapshots originate in the server domain. Flutter submits intentions only.
- **II. Private Information Isolation — PASS**: Public table contracts contain no hole-card field. Player snapshots are routed per room/player and contain only the recipient's cards. Showdown evidence is a separate authorized public projection.
- **III. Poker-Rule Correctness — PASS**: The design records blind and heads-up rules, minimum full raises, street completion, fold wins, hand ranking, tied awards, odd chips, and explicit rejection of all-ins/side pots.
- **IV. Tests Protect Game Invariants — PASS**: The plan requires domain, contract, integration, and Flutter tests, including privacy and chip-conservation regressions.
- **V. MVP Simplicity — PASS**: Existing in-memory state, REST commands, WebSocket snapshots, and current server/mobile modules are reused; excluded capabilities remain excluded.
- **Technical/Product Constraints — PASS**: Spring Boot remains authoritative, Flutter remains the two-mode client, REST performs lifecycle/actions, and WebSockets publish separated live views.
- **Post-design re-check — PASS**: The data model and contracts preserve every gate; no exception or complexity waiver is required.

## Project Structure

### Documentation (this feature)

```text
specs/001-play-holdem-hand/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── rest-api.yaml
│   └── websocket-events.md
└── tasks.md                 # Created later by $speckit-tasks
```

### Source Code (repository root)

```text
server/
├── src/main/java/com/whosthepot/
│   ├── game/                # Hand aggregate, deck, evaluator, projections, broadcasts
│   ├── room/                # Room aggregate, REST commands/DTOs, room service
│   └── config/              # REST/WebSocket configuration
└── src/test/java/com/whosthepot/
    ├── game/                # Rules, transitions, showdown, privacy, concurrency
    └── room/                # Start/action contract and room integration tests

mobile/
├── lib/src/
│   ├── models/              # Public/private state and action/result models
│   ├── network/             # REST command and WebSocket subscription clients
│   └── features/
│       ├── table/           # Public table, board, pot, turn, result
│       └── player/          # Own cards, legal actions, rejection/result feedback
└── test/                    # Model, network, table, and controller widget tests
```

**Structure Decision**: Use the existing `server/` plus `mobile/` split. Infrastructure and website modules are unaffected because this feature is session-local gameplay delivered through existing interfaces.

## Complexity Tracking

No constitution violations require justification.
