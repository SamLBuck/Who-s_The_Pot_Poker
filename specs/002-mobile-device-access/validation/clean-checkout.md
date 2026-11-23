# Clean-Checkout Validation

## Generated platform baseline

- Windows Flutter: 3.38.5 stable, revision `f6ff1529fd6d8af5f706051d9251ac9231c83407`
- Dart: 3.10.4
- Android shell generated on Windows: 2026-08-27
- Android generated minimum: `flutter.minSdkVersion` (Flutter 3.38.5 defines API 24); the clean checkout's merged Debug and Release manifests confirm effective API 24 with target SDK 36
- iOS/iPadOS generated minimum: 13.0 in `mobile/ios/Runner.xcodeproj/project.pbxproj`
- Existing Dart and Windows application sources preserved during generation: Yes

## Windows Android reproduction

- Date/branch/commit: 2026-11-22; remote branch `feat/mobile-device-access`; `0320dd11e2a078a1cb3efd29ebd714e1d01f9f5c`
- Clean-checkout commands/toolchain: cloned with `git clone --branch feat/mobile-device-access --single-branch`; Flutter 3.38.5 stable revision `f6ff1529fd6d8af5f706051d9251ac9231c83407`; Dart 3.10.4; Android SDK 36.0.0 at `C:\Apps\android-sdk`; Temurin Java 21.0.13+9 at `C:\Apps\jdk-21\jdk-21.0.13+9`; Gradle 8.14; Docker Desktop server verification
- Shared validation: `dart format --output=none --set-exit-if-changed lib test` inspected 31 files with no changes; `flutter analyze --no-pub` found no issues; `flutter test --no-pub` passed all 70 tests
- Server validation: `docker build --no-cache --progress=plain -t whos-the-pot-clean-0320dd1 .` compiled 36 main and 13 test sources and passed all 44 tests; the image runtime user is `poker:poker`; a temporary container returned `{"status":"ok"}` from `/api/health`
- Android artifact: `flutter build apk --debug --no-pub` succeeded; `build/app/outputs/flutter-apk/app-debug.apk` is 146,024,631 bytes with SHA-256 `B2F34751D9924999DDC5A156D3683752872CFE85BB6BCED081423051247764D0`
- Source edits required after checkout: None. Final `git status --porcelain` and `git diff --exit-code` were clean; only ignored `.dart_tool`, plugin metadata, generated Gradle wrapper/local properties, `.gradle`, and `build` outputs were created
- Debug/Release cleartext boundary: generated merged Debug and Release manifests both use minimum API 24, target API 36, and Internet permission; Debug sets `usesCleartextTraffic="true"` plus `networkSecurityConfig`; Release sets `usesCleartextTraffic="false"` and has no network-security config
- Result/blockers: Android build/test/manifest and server reproduction passed without source edits. On this host, a normal first `flutter pub get` resolves packages but exits before fresh plugin-symlink creation because Windows Developer Mode is disabled; `--no-pub` validation succeeds after resolution. Enable Developer Mode with `start ms-settings:developers` and rerun `flutter pub get` to close that environment prerequisite. T040 remains open until both this normal command and the Mac Mini reproduction pass.

## Mac Mini Apple reproduction

- Flutter revision pin: Pending
- macOS/Xcode/CocoaPods commands/toolchain: Pending
- Source edits required after checkout: Pending; expected none
- Debug versus Release/Profile plist boundary: Pending
- Result/blockers: Pending
