# Research: Mobile Device Access

## Platform delivery sequence

**Decision**: Generate and version both Android and iOS shells, implement shared behavior once, validate Android first from Windows, then validate iOS and mixed-platform play from the Mac Mini.

**Rationale**: Android is independently deliverable now. Creating both shells together prevents Android-only assumptions while the Mac Mini supplies Apple's toolchain and signing environment.

**Alternatives considered**: Android-only scope delays Apple constraints; blocking Android on iOS delays the fastest milestone; separate native apps duplicate networking, privacy, and UI.

## Backend address configuration

**Decision**: Store one canonical origin such as `http://192.168.1.50:8081`, derive the WebSocket scheme and `/ws` path, and inject both endpoints into all clients.

**Rationale**: One origin prevents REST/WebSocket drift. Manual entry satisfies the milestone without discovery infrastructure and works with changing LAN addresses.

**Alternatives considered**: Compile-time addresses require rebuilds; separate fields invite mismatches; automatic discovery adds advertisement and permission complexity.

## Persistence boundary

**Decision**: Persist only the last successfully validated origin using the Flutter-supported preferences abstraction. Do not persist failed input, room membership, player identity, cards, or credentials.

**Rationale**: The origin is non-secret convenience data. Saving only after compatibility validation avoids making typos the default and preserves the no-reconnection scope.

**Alternatives considered**: Secure storage is unnecessary without secrets; saving every edit harms recovery; saving room/player state expands scope.

## Compatibility and diagnostics

**Decision**: Use `GET /api/health` with a five-second timeout. Only a 2xx `{"status":"ok"}` response is compatible. Map input, timeout/transport, HTTP, and incompatible-body failures to a privacy-safe diagnostic taxonomy.

**Rationale**: The endpoint already exists and contains no game state. Typed diagnostics are actionable and testable without exposing raw exceptions or bodies.

**Alternatives considered**: A second discovery endpoint duplicates behavior; WebSocket-first probing obscures basic failures; raw exceptions expose internals.

## LAN server exposure

**Decision**: Keep port 8081 and document an explicit development bind address plus narrowly scoped host firewall access. The host LAN address is entered at runtime, never embedded in source.

**Rationale**: Physical devices cannot reach a PC through device-local loopback. Explicit exposure is auditable without becoming internet hosting.

**Alternatives considered**: Implicit bind defaults are harder to diagnose; containers are unnecessary; internet tunnels conflict with same-network scope.

## Development transport policy

**Decision**: Permit LAN HTTP/WS only in debug builds through native build-variant isolation plus a shared-Dart transport guard. Android `main` denies cleartext and only its debug source set enables a network-security configuration. Apple Release/Profile use the normal plist without an ATS exception; Debug uses a distinct plist containing the development allowance. Shared endpoint validation permits HTTP/derived WS only when an injected debug policy enables it. Future release connectivity requires HTTPS/WSS and a separate security review.

**Rationale**: Self-signed TLS would add certificate trust work to every device. Distinct native build inputs prevent release inheritance, while the Dart guard protects against native configuration drift. Manual address entry does not require Bonjour discovery declarations.

**Alternatives considered**: Global release cleartext is unsafe; production PKI is disproportionate; ignoring platform policies causes opaque device-only failures.

## Platform support floor

**Decision**: Generate both missing shells with the same pinned stable Flutter SDK and retain its generated deployment floors unless a selected dependency demonstrably requires a higher floor. The currently installed Flutter 3.38.5 stable toolchain generates Android API 24 and iOS/iPadOS 13.0 minimums; implementation must confirm the effective values in generated project files.

**Rationale**: Generated floors align the application with the toolchain actually used to build it and avoid arbitrary legacy promises. Recording exact SDK, framework revision, effective minimums, and physical-device OS versions makes the support claim reproducible across Windows and Mac.

**Alternatives considered**: Lower hand-selected floors add compatibility burden; higher floors exclude devices without evidence; independent host SDKs can generate divergent shells; using only devices on hand as the support contract is unnecessarily narrow.

## Physical-device evidence

**Decision**: Automate shared logic and the full table/player phone/tablet, portrait/landscape, 100%/200% text-scale matrix. Record Android, Apple, and mixed-platform runs with SDK/minimum/device OS versions, host environment, debug build mode, roles, privacy observations, and results. Once per platform, time an unfamiliar tester on a fresh install from opening the instructions until a successful backend test reveals the home choices; require no more than two minutes.

**Rationale**: Automated tests cannot prove signing, installation, firewall reachability, prompts, or real Wi-Fi behavior.

**Alternatives considered**: Emulator-only validation misses the target risks; unstructured notes are not reproducible; store distribution is unnecessary.
