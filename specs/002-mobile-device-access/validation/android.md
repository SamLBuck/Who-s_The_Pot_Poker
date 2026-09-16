# Android Validation

## Toolchain and artifact

- Date: Pending
- Flutter version/revision: 3.38.5 / `f6ff1529fd6d8af5f706051d9251ac9231c83407`
- Dart version: 3.10.4
- Generated/effective minimum OS: Android API 24 (confirm from generated build output)
- Compile/target SDK: Pending
- Windows/Android tool versions: Windows 11 Pro 25H2; Android SDK not installed or configured (`flutter doctor -v`, 2026-08-27)
- Debug artifact/path: Blocked before Gradle invocation because Flutter could not locate an Android SDK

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
- Layout matrix reference (phone/tablet, portrait/landscape, 100%/200% text): Pending.
- Overall result/blockers: Automated Dart analysis and targeted mobile tests pass. Android manifest merge, APK build, installation, and physical-device checks are blocked until Android Studio/SDK tooling is installed and configured.
