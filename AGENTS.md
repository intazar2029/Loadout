# Loadout — Agent & Developer Guide

Native iOS 17.0+ fitness, nutrition, habit, and focus tracking app designed to be developed on Windows, compiled into an unsigned `.ipa` via GitHub Actions (`macos-15`), and sideloaded with **SideStore** (free personal Apple Account).

## Single Source of Truth

- **`project.yml`** is the sole source of truth for the Xcode project.
- **Never** create, commit, or hand-edit `.xcodeproj` or `.pbxproj` binaries.
- To generate the Xcode project on macOS:
  ```bash
  brew install xcodegen
  xcodegen generate
  ```

## Target & Bundle Layout

| Target | Type | Bundle ID |
| --- | --- | --- |
| `Loadout` | Application | `com.ayaan.loadout` |
| `LoadoutWidgets` | WidgetKit App Extension | `com.ayaan.loadout.widgets` |

Shared files compiled into **both** targets via `project.yml`:
- `Shared/RestTimerAttributes.swift` (`ActivityAttributes` + timer notification keys)
- `Shared/DeepLinks.swift` (`loadout://` URL scheme parser/builder)
- `LoadoutWidgets/RestTimerIntents.swift` (`LiveActivityIntent` buttons so Lock Screen controls run silently in the app process)

## SideStore / Free Apple Account Guardrails

DO NOT add any of the following (they require paid entitlements or fail SideStore signing):
- App Groups (`com.apple.security.application-groups`)
- HealthKit (`com.apple.developer.healthkit`)
- iCloud / CloudKit (`com.apple.developer.icloud-*`)
- Push Notifications (`aps-environment`)
- Sign in with Apple (`com.apple.developer.applesignin`)
- Any `.entitlements` file

### Widget Communication Rules
- `LoadoutWidgets` must **never** read the main app's SwiftData store.
- Live Activities (`RestTimerLiveActivity`) receive state directly through `RestTimerAttributes.ContentState` (`endTime`, `startTime`, `exerciseName`, `setNumber`, `isFocusMode`).
- Quick-Launch widgets navigate strictly via `loadout://` deep links (`start-workout`, `log-meal`, `habits`, `focus`) handled in `LoadoutApp.swift` via `.onOpenURL`.

## Swift & SwiftUI Guardrails

- Keep `Loadout/Views/ProgressView.swift` defining `struct AnalyticsProgressView: View` so it never shadows `SwiftUI.ProgressView`.
- Guard every `Text(timerInterval:countsDown:)` and `ProgressView(timerInterval:countsDown:)` call so `lowerBound <= upperBound`.
- Register every `@Model` class inside `.modelContainer(for: [...])` in `Loadout/App/LoadoutApp.swift`.
- Use non-deprecated ActivityKit APIs (`ActivityContent(state:staleDate:)`, `end(nil, dismissalPolicy: .immediate)`).
- Always check `ActivityAuthorizationInfo().areActivitiesEnabled` before calling `Activity.request(...)`.

## Unsigned CI Build Command

```bash
xcodebuild -project Loadout.xcodeproj -scheme Loadout -configuration Release -sdk iphoneos -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
```
