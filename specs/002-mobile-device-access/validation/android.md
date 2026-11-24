# Android Validation

## Toolchain and artifact

- Date: 2026-11-22 (automated host validation and clean-checkout native Debug build complete)
- Flutter version/revision: 3.38.5 / `f6ff1529fd6d8af5f706051d9251ac9231c83407`
- Dart version: 3.10.4
- Generated/effective minimum OS: Android API 24, confirmed in the Debug and Release merged manifests
- Compile/target SDK: compile SDK 36 / target SDK 36
- Windows/Android tool versions: Windows 11 Pro 25H2; Flutter 3.38.5 at `C:\Apps\flutter`; portable Temurin Java 21.0.13+9; Gradle 8.14; Android SDK at `C:\Apps\android-sdk`; Command-line Tools 22.0; platform android-36; Build-Tools 36.0.0 and 35.0.0; NDK 28.2.13676358; CMake 3.22.1; all Android licenses accepted
- Debug artifact/path: `mobile/build/app/outputs/flutter-apk/app-debug.apk` (rebuilt 2026-11-22; 146,024,061 bytes; SHA-256 `160DDE2DC12A43FF1DACF5C1AC226C39FEF971436FA0E3619EBF0ACEA0A50961`). The clean commit `0320dd11e2a078a1cb3efd29ebd714e1d01f9f5c` produced an independently validated artifact recorded in `validation/clean-checkout.md`.
- Manifest boundary: Debug merged manifest includes `INTERNET`, `usesCleartextTraffic="true"`, and `networkSecurityConfig="@xml/network_security_config"`; Release includes `INTERNET`, sets `usesCleartextTraffic="false"`, and has no debug network-security config.

## Physical devices

| Device | OS | Role/mode | Install/launch | Notes |
|---|---|---|---|---|
| Pending | Pending | Table/player | Pending | Pending |

## Acceptance evidence

- Fresh-install unfamiliar-tester duration (instructions opened to home choices): Pending; must be <= 2 minutes.
- Backend configure/test/persist/reset: Pending.
- Create/join/start/act/result: Pending.
- Restart persistence: Pending.
- Pre-showdown public/private isolation: Pending.
- Layout matrix reference (phone/tablet, portrait/landscape, 100%/200% text): Automated in `mobile/test/mobile_layout_test.dart`; all cases verify critical-control reachability and safe-area bounds in the 73-test passing suite.
- Overall result/blockers: Dependency setup, formatting, analysis, all 73 Flutter tests, Debug and Release manifest inspection, the Android Debug APK build, and an unsigned Android Release App Bundle build pass. Installation and physical-device checks remain open because they require two connected Android devices and an unfamiliar tester; SDK licensing is no longer a blocker. Signing remains an owner-controlled release step.
