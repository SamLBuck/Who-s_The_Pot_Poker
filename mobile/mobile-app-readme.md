# Who's the Pot Mobile

Flutter provides a public table and private player controllers. The server is the
only authority for cards, legal actions, versions, chip movements and winners.
Each joined player receives a private session capability; public player IDs do
not authorize betting or private subscriptions. Session credentials stay in
memory, not in the saved backend profile. Restarting the app does not resume a
seat; coordinate a fresh game if a participant loses their session.

## Pinned toolchain

Use Flutter 3.38.5, framework revision
`f6ff1529fd6d8af5f706051d9251ac9231c83407`, Dart 3.10.4 on both Windows and Mac.
Android uses Java 21 to run Gradle. Android's generated minimum is API 24;
Apple's generated minimum is iOS/iPadOS 13.0. See validation records for effective
build settings and dependency-driven changes.

The validated Windows SDK is at `C:\Apps\flutter`. If `flutter` is not found,
add it to the current PowerShell session before running the commands below:

```powershell
$env:Path = "C:\Apps\flutter\bin;$env:Path"
flutter --version
```

## Android on Windows

Install Android Studio, its SDK and Command-line Tools 22 for this Flutter
version. Command-line Tools 23 changed license output and is incompatible with
this version's doctor license parser. In SDK Manager enable Show Package Details
if selecting a specific version. Enable Windows Developer Mode before the first
`flutter pub get` so Flutter can create native-plugin symlinks; open the setting
with `start ms-settings:developers`, enable **Developer Mode**, and reopen the
terminal. Point Flutter at a Java 21 installation:

```powershell
flutter config --jdk-dir="C:/Program Files/Eclipse Adoptium/jdk-21.0.9.10-hotspot"
flutter doctor --android-licenses
flutter doctor -v
flutter pub get
flutter build apk --debug
flutter devices
flutter run -d <device-id>
```

Commands run from `mobile/`; substitute your actual JDK path and device ID.
Build output: `build/app/outputs/flutter-apk/app-debug.apk`. For a physical phone,
enable Developer options/USB debugging, connect USB and approve the computer.
An emulator can be created in Android Studio's Device Manager; download only one
system image to conserve disk. Leave several GB free for builds and emulator
startup. The Visual Studio C++ warning only concerns Windows desktop builds.

## Local browser clients

The tracked Flutter web launcher supports lightweight local multiplayer test
clients. With the backend running on the same Windows machine, start one local
web development server:

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357
```

Open `http://127.0.0.1:7357` in Chrome, Edge, or isolated browser profiles.
Enter `http://localhost:8081` in each browser client's backend field. Android
emulators must instead use `http://10.0.2.2:8081` to reach the Windows host.

Use different browsers or profiles when independent persisted client state is
important. This web target is for trusted local development and gameplay
testing; it is not configured or approved for public hosting.

## Android release preflight

An unsigned Release App Bundle can be compiled without creating credentials:

```powershell
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`. Without a local
`android/key.properties`, this file is intentionally unsigned and cannot be
uploaded. Before the first Play Console record or signed build, the owner must:

1. Replace the provisional `com.example.whos_the_pot` application ID and
   namespace with the permanent product identity.
2. Create and securely retain an upload key, copy `android/key.properties.example`
   to the ignored `android/key.properties`, and enroll in Play App Signing.
3. Increment the `version` in `pubspec.yaml` for every upload; never reuse a
   Play version code.
4. Provide a reviewer-accessible HTTPS/WSS backend or an approved full demo
   path. Release builds reject local HTTP/WS by design.
5. Complete the privacy, content-rating, store-listing, signing, and physical
   testing gates in `../RELEASE_READINESS.md`.

Confirm signing before upload with the JDK `jarsigner -verify -certs` command.
Do not treat a successful unsigned build as a store-ready artifact.

Run the backend from `server/`:

```powershell
mvn spring-boot:run "-Dspring-boot.run.arguments=--server.address=0.0.0.0"
```

If Maven is unavailable locally, use the tested Docker fallback from `server/`:

```powershell
docker build --progress=plain -t whos-the-pot-server .
docker run --rm --name whos-the-pot-server -p 8081:8081 whos-the-pot-server
```

Allow inbound TCP 8081 only on the trusted Private firewall profile and local
subnet. Use `http://<computer-LAN-IP>:8081` on a phone, or
`http://10.0.2.2:8081` on the Android emulator. Test `/api/health` from the device
browser first if connectivity fails. Guest Wi-Fi may isolate clients.

## Connection and gameplay

Test and save the server origin (no `/api` or `/ws` suffix). REST and live updates
use the same origin. The successful address is persisted and can be edited/reset
from Connection settings. Start Table creates a room; two distinct controllers
join with that room code. Only the host starts the hand. Controllers show the
server's available choices and wager bounds. Fold wins and showdowns settle on
the server and show the resulting awards.

A lost live connection preserves the last authoritative screen and disables
play; it does not reconnect or resume a seat automatically. Return to setup and
coordinate a fresh session. Raw response bodies and private credentials must
never be displayed in diagnostics.

## Apple on the Mac Mini (pending hardware validation)

On the Mac, check out the same repository and pin the Flutter SDK itself to the
revision above (do not reset the application checkout). Use an installed Xcode
compatible with that Flutter release; record `xcodebuild -version` and
`flutter doctor -v`. Install CocoaPods if the toolchain requests it.

```bash
flutter --version
flutter pub get
flutter build ios --debug --no-codesign
open ios/Runner.xcworkspace
```

In Xcode select Runner, a personal development team under Signing & Capabilities,
and an available bundle identifier, then select the connected device. Enable
Developer Mode on the device if requested, trust the development identity and
allow the app's local-network prompt. Run with Xcode or
`flutter run -d <apple-device-id>`. Use the backend's LAN address, not the
phone's localhost. Record build, permission, physical-device and mixed-platform
results in `specs/002-mobile-device-access/validation/`.

Only Debug uses `Runner/Info-Debug.plist` with a development ATS allowance.
Release/Profile use `Runner/Info.plist`, with local-network explanation but no
ATS exception or Bonjour discovery. Verify the effective settings on the Mac:

```bash
xcodebuild -project ios/Runner.xcodeproj -scheme Runner -configuration Debug -showBuildSettings
xcodebuild -project ios/Runner.xcodeproj -scheme Runner -configuration Release -showBuildSettings
xcodebuild -project ios/Runner.xcodeproj -scheme Runner -configuration Profile -showBuildSettings
```

Check `INFOPLIST_FILE`, `IPHONEOS_DEPLOYMENT_TARGET` and the processed application
plist. Static source inspection on Windows is not an iOS build or signing test.

## Secure distribution boundary

Android's main manifest denies cleartext; only Debug adds the permissive network
security XML. Shared Dart transport validation also rejects HTTP/WS outside
Debug. Release/Profile need a valid HTTPS endpoint and derived WSS connection.
Before hosting, require HTTPS/WSS, restrict access to intended testers, and keep
server request/body logging disabled.

Copy `android/key.properties.example` to ignored `android/key.properties` and
supply your own signing-key path and passwords locally. Keystores, passwords and
key.properties must never be committed. Without that file Release is unsigned;
it is not installable/distributable until signed. Do not share a debug APK as a
production release. The application ID remains provisional until the owner
selects their distribution namespace before first external release.

## Checks

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Physical Android and Apple installation, a two-minute unfamiliar-tester setup,
mixed-platform hands and the ten-person gameplay usability evaluation require
real hardware/people and are tracked independently from automated results.
