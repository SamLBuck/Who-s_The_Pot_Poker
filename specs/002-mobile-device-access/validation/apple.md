# Apple Validation

## Toolchain and artifact

- Date: Pending
- Flutter version/revision: 3.38.5 / `f6ff1529fd6d8af5f706051d9251ac9231c83407`
- Dart version: 3.10.4
- Generated source minimum OS: iOS/iPadOS 13.0; effective Mac build confirmation pending
- macOS/Xcode/CocoaPods versions: Pending
- Debug signing identity description (no credentials): Pending
- Debug artifact/path: Pending

## Physical devices

| Device | OS | Role/mode | Install/launch | Notes |
|---|---|---|---|---|
| Pending | Pending | Table/player | Pending | Pending |

## Acceptance evidence

- Debug plist contains development ATS allowance: Pending.
- Release/Profile plist inputs contain no development ATS allowance: Pending.
- Local-network prompt/result: Pending.
- Fresh-install unfamiliar-tester duration (instructions opened to home choices): Pending; must be <= 2 minutes.
- Backend configure/test/persist/reset: Pending.
- Create/join/start/act/result: Pending.
- Restart persistence and pre-showdown privacy: Pending.
- Layout matrix reference (phone/tablet, portrait/landscape, 100%/200% text): Automated iPhone/iPad cases in `mobile/test/mobile_layout_test.dart`, including critical-control reachability and safe-area bounds, are included in the 63-test passing Flutter suite.
- Overall result/blockers: Shared automated layout coverage passes. Mac/Xcode toolchain confirmation, processed Debug/Release/Profile plist inspection, unsigned iOS compilation, signing, installation, and physical-device acceptance remain pending.
