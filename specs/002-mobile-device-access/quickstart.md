# Quickstart Validation: Mobile Device Access

## Baseline evidence (2026-08-27, Windows)

- Flutter formatting/analysis/test command was attempted from `mobile/` but the Flutter tool produced no output and exceeded the 120-second execution limit. Treat SDK startup or lock contention as an environment blocker until rerun.
- Maven tests were attempted from `server/` with Maven 3.9.16 and Java 21. The JVM stopped before test execution because Windows could not reserve 264,241,152 bytes: paging file too small (`errno=1455`). Increase available memory/page-file capacity and rerun.
- `flutter pub get` resolved `shared_preferences` 2.5.5 and updated the lockfile, then exited because Windows Developer Mode is disabled and plugin builds require symlink support. Enable Developer Mode before Flutter test/build validation.
- Windows Developer Mode was subsequently enabled and `flutter pub get` passed. `flutter doctor -v` then confirmed no Android SDK is installed/configured, so `flutter build apk --debug` cannot start until Android Studio and SDK components are installed.
- No baseline failure was attributed to application assertions; both blockers occurred before usable test results were produced.

## Prerequisites

- Java 21 and Maven.
- Windows with Flutter Android tooling, Android SDK, USB debugging, and a physical Android device.
- Mac Mini with the same checkout, Flutter, Xcode, CocoaPods when required, and an Apple device available for development signing.
- Backend host and devices on one trusted local network without client isolation.

## Automated shared validation

From `mobile/`:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Expected: origin normalization, endpoint derivation, debug/release transport policy, health probing, persistence, diagnostics, privacy-safe messages, gameplay/privacy regressions, and the full table/player phone/tablet, portrait/landscape, 100%/200% text-scale layout matrix pass.

From `server/`:

```powershell
mvn test
```

Expected: health, room, gameplay, WebSocket, and privacy tests pass. Formal gameplay latency validation is outside this milestone.

## Start a LAN-reachable backend on Windows

```powershell
cd server
mvn spring-boot:run "-Dspring-boot.run.arguments=--server.address=0.0.0.0"
```

Find the active private-network address:

```powershell
Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' }
```

Allow inbound TCP 8081 only on the trusted private network through Windows Firewall administration. From another device, open:

```text
http://<windows-lan-address>:8081/api/health
```

Expected: `{"status":"ok"}`.

## Android development validation

From `mobile/` on Windows:

```powershell
flutter doctor
flutter devices
flutter build apk --debug
flutter run -d <android-device-id>
```

Record `flutter --version`, the effective generated Android minimum/target settings, and the physical device model/OS. On the device, enter `http://<windows-lan-address>:8081`, test/save it, restart to verify persistence, exercise both modes, and check malformed, unreachable, incompatible, and interrupted states.

## Apple development validation

On the Mac Mini from `mobile/`:

```bash
flutter doctor
flutter pub get
flutter devices
flutter build ios --debug --no-codesign
flutter run -d <ios-device-id>
```

Use Xcode to select the development team/signing identity when required. Record `flutter --version`, Xcode version, the effective generated Apple deployment target, and the physical device model/OS. Run the backend with a LAN-reachable bind on Windows or the Mac Mini. Accept the local-network prompt, test/save the origin, restart to verify persistence, exercise both modes, and verify denied/unreachable guidance.

## Timed first-time setup acceptance

Once per platform family, give an unfamiliar tester a fresh install and the project instructions. Start timing when the tester opens the instructions. Stop when the application successfully tests the reachable same-network backend and displays the home choices. Record the result and require no more than two minutes.

## Mixed-platform acceptance

With one public table and at least two players spanning both platforms:

1. Connect all devices to one backend origin.
2. Create and join one room.
3. Complete one fold-win and one showdown hand.
4. Confirm each player sees only their own cards before authorized reveal.
5. Confirm action versions, board, actor, awards, and results match.
6. Interrupt one device and verify a disconnected state without local progression.

Record each run using [data-model.md](data-model.md). Physical-device evidence is mandatory for SC-001, SC-003, SC-004, and SC-008.

## Release boundary

This validates development-signed debug builds on the same network only. Android and Apple Release/Profile artifacts must not inherit debug cleartext allowances, and shared endpoint validation must reject HTTP when debug cleartext is disabled. Local signing and direct installation do not approve public-network or store release; future release connectivity requires HTTPS/WSS and a separate release-security review.
