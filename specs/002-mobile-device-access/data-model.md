# Data Model: Mobile Device Access

## Backend Connection Profile

Represents the single backend used for all room and game communication on one device.

Fields:

- `origin`: canonical HTTP/HTTPS origin with scheme, host, and optional port; no path, query, fragment, credentials, or trailing slash.
- `websocketEndpoint`: derived WS/WSS endpoint with the same authority and `/ws`; never independently edited or persisted.
- `lastValidatedAt`: local time of the latest successful compatibility check.

Validation rules:

- Scheme is `http` or `https`.
- Host is a valid hostname, IPv4 literal, or bracketed IPv6 literal.
- Port, when present, is 1-65535.
- User information, query, fragment, and non-root paths are rejected.
- Loopback is allowed for desktop/emulator development but produces physical-device guidance.
- Persistence occurs only after a successful compatibility check.

State transitions:

```text
empty -> editing -> validating -> valid/saved
                 -> invalid-input
                 -> unreachable
                 -> incompatible
saved -> editing -> validating -> saved(new origin)
saved -> reset -> empty
```

## Connection Diagnostic

Privacy-safe validation or monitoring outcome.

Fields:

- `kind`: `connected`, `invalidInput`, `unreachable`, `incompatible`, or `disconnected`.
- `message`: actionable explanation containing no raw body or private state.
- `retryAllowed`: whether the same origin can be retried.
- `changeAddressRecommended`: whether editing is the primary recovery.

Rules:

- `connected` requires the compatible health response.
- `invalidInput` occurs without a request.
- `unreachable` covers timeout, resolution, refusal, and isolation when not safely distinguishable.
- `incompatible` covers non-success status, malformed health response, or the wrong service.
- `disconnected` preserves the last authoritative display and does not imply reconnection or local progression.

## Device Build

Fields:

- `platformFamily`: Android or Apple.
- `applicationVersion`: project version/build number.
- `flutterSdkVersion`: exact stable Flutter SDK and framework revision used to generate and build the shell.
- `generatedMinimumOsVersion`: effective platform minimum retained from that SDK's generated shell.
- `buildMode`: debug for local HTTP/WebSocket validation in this milestone.
- `signingIdentity`: non-secret description of local development signing; credentials are never committed.

## Physical-Device Validation Run

Fields:

- date, platform, Flutter SDK/revision, generated minimum OS version, device model, and device OS version;
- development host environment;
- backend network category without secrets;
- installed build version;
- tested table/player roles;
- configure, test, persist, create, join, start, act, result, and disconnect outcomes;
- privacy observations;
- fresh-install unfamiliar-tester setup duration, measured from opening the instructions until home choices appear;
- automated layout-matrix result for both modes at phone/tablet sizes, portrait/landscape, and 100%/200% text scale;
- pass/fail and actionable notes.

Relationships:

- A device build participates in many validation runs.
- Each run uses one backend profile.
- Mixed-platform evidence references at least one Android and one Apple run against the same backend session.
