# Market Release Readiness

Status: 2026-11-23

This repository can produce tested development builds and an unsigned Android
release bundle. It is not yet approved for public internet exposure or store
submission.

## Verified today

- Flutter formatting and analysis pass.
- The full Flutter suite passes, including Android/iOS release transport
  boundary checks.
- All 44 server tests pass in the tested container build.
- Android targets API 36 with minimum API 24.
- Android Release denies cleartext and shared Dart requires HTTPS/WSS outside
  Debug.
- Apple Release/Profile source plists contain no development ATS exception;
  Debug uses its separate development plist.
- The included AWS load-balancer configuration now probes the server's real
  `/api/health` endpoint, with a stack-synthesis regression test.
- An unsigned Android Release App Bundle builds at
  mobile/build/app/outputs/bundle/release/app-release.aab.
- The unsigned bundle built on 2026-11-23 is 41,811,171 bytes with SHA-256
  9CF874F197CFC3165FE565DE90EF42D932C464AFA5669FF967D3C94EA09667CC.

The bundle is intentionally not uploadable: no owner signing key was created or
used.

## Owner decisions required

1. Choose one permanent reverse-DNS product identity for both stores. Current
   Android and Apple identifiers still begin with com.example.
2. Choose the release product model:
   - private same-network play with a user-operated server; or
   - a consumer service with an operated HTTPS/WSS backend.
3. Choose the public developer/legal name, support contact, privacy contact,
   privacy-policy URL, and support URL.
4. Confirm the product will never support real-money wagering, prizes, or
   redeemable chips, and choose the intended age audience.
5. Approve final app icon, launch treatment, screenshots, and store copy.
6. Provide or create Apple and Google developer accounts and owner-controlled
   signing credentials.

Do not register a store record or upload a build until the permanent identifier
is chosen. Store identifiers cannot be treated as disposable configuration.

## Private-device beta gate

- Enable Windows Developer Mode and rerun a clean flutter pub get.
- Install and exercise both modes on two physical Android devices.
- Complete restart-persistence, privacy, and unfamiliar-tester timing checks.
- On the Mac Mini, build with the pinned Flutter toolchain and current Xcode,
  verify processed plists, development-sign, and test physical Apple hardware.
- Complete Android-only, Apple-only, and mixed-platform hands.

## Store beta gate

- Replace com.example identifiers consistently.
- Create owner-controlled Android upload signing and Apple signing profiles.
- Produce a signed Android App Bundle and an Apple archive.
- Provide a review-accessible HTTPS/WSS backend or an approved full demo mode.
- Publish an accurate privacy policy and add an in-app privacy/support surface.
- Complete Google Data Safety and Apple App Privacy answers from
  store/privacy-data-inventory.md.
- Prepare icons, feature graphic, iPhone/iPad/Android screenshots, descriptions,
  age ratings, support details, and reviewer instructions.
- Complete required Play closed testing if the account is subject to it, and
  TestFlight processing/device testing.

## Public-service gate

The current backend is intentionally a trusted-LAN, single-process MVP. Before
internet exposure:

- Decide whether rooms remain ephemeral or require shared durable state.
- Add room/token expiry, capacity limits, HTTP/WebSocket throttling, connection
  limits, and edge DDoS protection.
- Configure consistent REST and WebSocket origin policy.
- Terminate TLS at a reviewed proxy/load balancer and test HTTPS/WSS end to end.
- Add privacy-safe metrics, readiness, alerts, incident response, rollback, and
  key-rotation procedures.
- Validate restart, deployment, slow-client, load, and abuse behavior.
- Reduce infrastructure IAM and secret exposure before deploying the included
  AWS stack.

## Repeatable validation

From mobile:

    dart format --output=none --set-exit-if-changed lib test
    flutter analyze
    flutter test
    flutter build apk --debug
    flutter build appbundle --release

An unsigned bundle is useful only as compilation and static-policy evidence.
Verify signing before any upload.

From server:

    docker build --no-cache --progress=plain -t whos-the-pot-server-validation .

Do not interpret a passing build as authorization to expose the current server
to the public internet.
