# Who's the Pot

A private, same-room Texas Hold'em game for friends: one screen shows the table,
and each player uses a private controller. Fake chips, no accounts, and a Java
server that controls cards, turns, legal actions and awards.

**Current target:** private Android testing. The app is not a public-release
candidate. Rooms disappear when the server restarts, disconnected seats cannot
be resumed, and all-ins/side pots are not supported in this MVP.

For the verified unsigned release artifact, store requirements, owner decisions,
privacy inventory, and public-backend gates, see
[RELEASE_READINESS.md](RELEASE_READINESS.md).

## Product decisions and development handoff

**Start here:** [docs/PRODUCT_DECISIONS.md](docs/PRODUCT_DECISIONS.md) is the canonical record of Sam's December 27–28 product decisions, including central hosting, accountless QR/browser joining, original-device recovery, administrator-controlled disconnect handling, durable state, and the shared-controller phone-in-the-pot experience.

Read it before planning work or changing requirements. The current code and older
specifications describe earlier milestones; the decision record describes the
approved target direction, including gated features and open questions. Do not
infer that the new decisions are already implemented.

## Start locally on Windows

Use Java 21 and Maven, plus Flutter **3.38.5** (framework
`f6ff1529fd6d8af5f706051d9251ac9231c83407`, Dart 3.10.4).
Android SDK Command-line Tools 22 work with this pinned Flutter; version 23's
changed license output is not recognized by its doctor check.
Enable Windows Developer Mode before the first `flutter pub get` so Flutter can
create the native-plugin symlinks used by `shared_preferences`. Open the setting
with `start ms-settings:developers`, enable **Developer Mode**, then reopen the
terminal.

If Flutter is installed at the validated `C:\Apps\flutter` location but is not
on `PATH`, prepare each new PowerShell terminal with:

```powershell
$env:Path = "C:\Apps\flutter\bin;$env:Path"
flutter --version
```

Start the backend and leave the terminal open:

```powershell
cd server
mvn spring-boot:run
```

If Maven is not installed locally, the tested Docker path builds the server,
runs `mvn verify` inside the build, and starts the LAN-bound runtime image:

```powershell
cd server
docker build --progress=plain -t whos-the-pot-server .
docker run --rm --name whos-the-pot-server -p 8081:8081 whos-the-pot-server
```

In another terminal:

```powershell
cd mobile
flutter pub get
flutter emulators
flutter emulators --launch EMULATOR_ID
flutter devices
flutter run -d emulator-5554
```

Replace `EMULATOR_ID` with an identifier printed by `flutter emulators`, and use
the actual running device ID from `flutter devices` for `flutter run`. If the
emulator is already running, skip launching it. In the app, enter
**http://10.0.2.2:8081** and tap
**Test and save**. This address reaches the Windows host from the Android
emulator. On the PC itself the health endpoint is
`http://localhost:8081/api/health`.

For physical Android phones, start the server with a LAN bind and use the
computer's LAN address instead. See [mobile setup](mobile/mobile-app-readme.md)
and [backend setup](server/server-readme.md). Keep all devices on a trusted
network. Use one table and at least two player sessions to play a hand.

For local multiplayer development without several physical devices, keep the
server running and start the Flutter web client from `mobile/`:

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357
```

Open `http://127.0.0.1:7357` in separate browser profiles or different
browsers, and configure each browser client with `http://localhost:8081`.
Continue to use `http://10.0.2.2:8081` inside the Android emulator. Separate
browser profiles prevent locally persisted connection settings from being
shared between test clients. Web is a local development surface, not a
publicly deployed release target.

## Validate and build

```powershell
cd server
mvn verify
```

Without local Maven, run the same Maven `verify` gate inside the Docker build
from `server/`:

```powershell
docker build --no-cache --progress=plain -t whos-the-pot-server-validation .
```

From a separate terminal at the repository root:

```powershell
cd mobile
flutter analyze
flutter test
flutter build apk --debug
```

The local-test APK is `mobile/build/app/outputs/flutter-apk/app-debug.apk`.
Debug permits local HTTP/WS; Profile/Release require HTTPS/WSS. Distribution
signing requires your own key; release builds no longer silently use a debug key.

## Deployment and status

No cloud resources are created by this repository. Docker is optional for local
development. Any hosted private test must provide HTTPS/WSS, restrict access to
the intended testers, and keep server request/body logging disabled.

- [001: complete a hand](specs/001-play-holdem-hand/tasks.md): gameplay and privacy;
  first-time-user evaluation remains a separate gate.
- [002: mobile devices](specs/002-mobile-device-access/tasks.md): connection setup,
  native transport boundaries and physical Android/Apple acceptance.
Apple builds require a Mac with Xcode and owner-controlled development signing.
Emulator and automated checks do not replace physical-device or usability evidence.

## Project layout

- `server/`: authoritative Spring Boot backend, REST and WebSocket contracts.
- `mobile/`: Flutter table and player experiences, native Android/iOS shells.
- `specs/`: specifications, implementation tasks and validation evidence.
- `website/`, `infrastructure/`: existing placeholders, not required for local play.
