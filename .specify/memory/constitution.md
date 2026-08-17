<!--
Sync Impact Report
- Version change: template -> 1.0.0
- Added principles:
  - I. Server-Authoritative Game State
  - II. Private Information Isolation
  - III. Poker-Rule Correctness
  - IV. Tests Protect Game Invariants
  - V. MVP Simplicity
- Added sections:
  - Technical and Product Constraints
  - Development Workflow and Quality Gates
- Removed sections: None
- Follow-up TODOs: None
-->

# Who's the Pot Constitution

## Core Principles

### I. Server-Authoritative Game State

The backend MUST be the sole authority for cards, legal actions, betting state,
winners, chip movement, turn order, and game transitions. Clients MUST submit
intentions and render server responses; they MUST NOT calculate or override
authoritative game outcomes. This rule prevents divergent state and client-side
manipulation.

### II. Private Information Isolation

Table clients MUST receive public game state only. A player client MUST receive
public state plus only that player's authorized private state. Another player's
hole cards MUST NOT be serialized, broadcast, logged, or returned before an
authorized showdown reveal. API models, WebSocket events, logs, and tests MUST
preserve this boundary because private-card disclosure breaks the game even when
the underlying poker logic remains correct.

### III. Poker-Rule Correctness

Betting, blinds, dealer rotation, side pots, all-ins, folds, street transitions,
showdown evaluation, and split pots MUST follow explicitly documented Texas
Hold'em rules. Game behavior MUST be deterministic for a given state and action.
Ambiguous rule behavior MUST be resolved in the feature specification before it
is implemented, and supported behavior MUST be covered by automated tests.

### IV. Tests Protect Game Invariants

Changes to game logic, room lifecycle, WebSocket broadcasting, or privacy
boundaries MUST include relevant automated tests. Privacy isolation and chip
conservation MUST have regression coverage. A defect fix SHOULD include a test
that fails without the fix whenever such a test is practical. Required tests
MUST pass before a feature is considered complete.

### V. MVP Simplicity

Implementations MUST favor clear, maintainable solutions over premature
abstraction. The MVP is limited to private rooms, fake chips, no accounts, Texas
Hold'em, and an authoritative state model that may remain in memory. Public
matchmaking, real-money behavior, rankings, long-term profiles, and other
out-of-scope capabilities require an explicit feature specification and scope
decision before implementation.

## Technical and Product Constraints

- Spring Boot is the authoritative backend.
- Flutter provides the table-display and player-controller experiences.
- REST handles room lifecycle operations; WebSockets deliver live game state.
- API and event contracts MUST distinguish public state from private player state.
- Secrets and environment-specific configuration MUST NOT be committed.
- User-visible failures MUST be actionable without exposing private or sensitive
  state.
- Backend and client contract changes MUST be planned together and remain
  compatible within the delivery boundary defined by the feature plan.

## Development Workflow and Quality Gates

- Each feature MUST begin with prioritized, independently testable user stories.
- Feature plans MUST identify affected backend, Flutter, REST, WebSocket, privacy,
  and testing boundaries.
- Generated tasks MUST include the automated tests required by this constitution.
- Relevant automated tests MUST pass before implementation is considered complete.
- Reviewers MUST verify server authority, information isolation, rule correctness,
  scope discipline, and test coverage when those concerns apply.
- Any necessary exception to a principle MUST be documented in the feature plan's
  Complexity Tracking section with its rationale and rejected simpler alternative.

## Governance

This constitution governs all feature specifications, plans, tasks, implementation,
and reviews for Who's the Pot. When another project document conflicts with it,
this constitution takes precedence.

Amendments require a documented rationale, an impact assessment for active
features, and an update to this file. Versions follow semantic versioning: MAJOR
for incompatible removals or redefinitions of governance, MINOR for new principles
or materially expanded requirements, and PATCH for non-semantic clarifications.
Every amendment MUST update the Last Amended date.

Every feature plan MUST perform a Constitution Check before implementation.
Reviewers MUST confirm compliance before a feature is declared complete.
Complexity or exceptions that cannot satisfy a principle MUST be explicitly
justified in the plan and approved as part of the normal review process.

**Version**: 1.0.0 | **Ratified**: 2026-08-17 | **Last Amended**: 2026-08-17
