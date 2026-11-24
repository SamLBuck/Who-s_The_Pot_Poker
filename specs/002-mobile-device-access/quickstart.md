# Quickstart Validation: Mobile Device Access

## Current automated evidence (2026-11-22, Windows)

- Restored the project-pinned Flutter 3.38.5 stable SDK (framework `f6ff1529fd6d8af5f706051d9251ac9231c83407`, Dart 3.10.4) at `C:\Apps\flutter`; the official archive checksum matched its published ETag/MD5.
- `flutter pub get` resolved and downloaded dependencies successfully in the working checkout. The clean-checkout run exposed Windows Developer Mode as a prerequisite for creating fresh native-plugin symlinks; this is now documented below.
- `dart format --output=none --set-exit-if-changed lib test` inspected 32 files and changed none.
- `flutter analyze` completed with no issues.
- `flutter test` passed all 73 tests after completing explicit port-boundary validation, default connection-policy wiring, restart/edit/reset lifecycle coverage, diagnostic classification, disconnected-settings coverage, and tracked Android/Apple release-transport checks, including canonical loopback guidance, endpoint/transport policy, persistence, diagnostics, disconnected-state handling, mixed-client version/privacy behavior, and the Android/iPhone/iPad layout matrix with critical-control reachability and safe-area bounds.
- A fresh multi-stage Docker server build compiled 36 main and 13 test source files. Maven passed all 44 tests with zero failures, errors, or skips, including subscription-race, slow-publisher lock, and controller-visible rejection-latency coverage.
- The built server image returned `{"status":"ok"}` from `/api/health` on a temporary container and is configured to run as the non-root `poker:poker` user.
- `flutter build apk --debug` succeeded in the working checkout with Flutter 3.38.5/Dart 3.10.4, Java 21.0.13+9, Gradle 8.14, Android API 24 minimum, and compile/target SDK 36. The current `mobile/build/app/outputs/flutter-apk/app-debug.apk` is 146,024,061 bytes with SHA-256 `160DDE2DC12A43FF1DACF5C1AC226C39FEF971436FA0E3619EBF0ACEA0A50961`; the independently built clean-checkout artifact is recorded separately in `validation/clean-checkout.md`.
- Inspected generated merged manifests: Debug includes Internet permission and the scoped cleartext network-security config; Release includes Internet permission, explicitly denies cleartext, and contains no debug network-security config.
- A remote clean clone of `feat/mobile-device-access` at `0320dd11e2a078a1cb3efd29ebd714e1d01f9f5c` required no tracked source edits: formatting, analysis, all 70 Flutter tests, the Android debug APK, Debug/Release merged manifests, a no-cache 44-test server image build, non-root runtime identity, and `/api/health` passed. The normal clean `flutter pub get` still exits after dependency resolution until Windows Developer Mode is enabled, so that environment prerequisite and the Mac/physical/human evidence remain open.

## Prerequisites

- Java 21 and Maven, or Docker Desktop for the tested containerized server path.
- Windows with Developer Mode enabled, Flutter Android tooling, Android SDK, USB debugging, and a physical Android device. Run `start ms-settings:developers` to open the required symlink setting before the first `flutter pub get`.
- Mac Mini with the same checkout, Flutter, Xcode, CocoaPods when required, and an Apple device available for development signing.
- Backend host and devices on one trusted local network without client isolation.

## Automated shared validation

From `mobile/`:

If the validated SDK at `C:\Apps\flutter` is not on `PATH`, first run
`$env:Path = "C:\Apps\flutter\bin;$env:Path"` in that PowerShell terminal.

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

When Maven is not installed locally, the tested equivalent from `server/` is:

```powershell
docker build --no-cache --progress=plain -t whos-the-pot-server-validation .
```

The server Dockerfile runs `mvn verify`; require all 44 tests and the image build
to pass.

## Start a LAN-reachable backend on Windows

```powershell
cd server
mvn spring-boot:run "-Dspring-boot.run.arguments=--server.address=0.0.0.0"
```

Docker fallback when local Maven is unavailable:

```powershell
cd server
docker build --progress=plain -t whos-the-pot-server .
docker run --rm --name whos-the-pot-server -p 8081:8081 whos-the-pot-server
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
