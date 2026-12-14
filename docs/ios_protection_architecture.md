# iOS Protection Architecture

SaifeAI uses **different native models** on Android vs iOS for social media protection.

## Android

- Accessibility Service reads on-screen text in social apps
- Keyword matcher triggers a full-page overlay inside the app
- Protected apps synced as Android package names

## iOS

- **Family Controls** (`ManagedSettingsStore.shield`) blocks entire apps
- User selects apps via **FamilyActivityPicker** (tokens required)
- Custom **Shield Configuration** extension shows SaifeAI-branded block screen
- Optional **DNS-over-HTTPS** via `NEDNSSettingsManager`
- Keywords are stored for shared Flutter UI but **cannot** trigger in-feed moderation on iOS

## Flutter shared layer

| Component | Android | iOS |
|-----------|---------|-----|
| `ProtectionKeywordStore` | Synced to native prefs | Synced to `ProtectionPrefs` (UserDefaults) |
| `ProtectionAppStore` | `packageNames` | `bundleIds` |
| Enable flow | Accessibility permission | Family Controls permission |
| `TextDetectionPipeline` | Active | Skipped (`android_only_pipeline`) |

## iOS bundle ID mapping

| App | Bundle ID |
|-----|-----------|
| TikTok | `com.zhiliaoapp.musically` |
| Instagram | `com.burbn.instagram` |
| YouTube | `com.google.ios.youtube` |
| Twitter / X | `com.atebits.Tweetie2` |
| Snapchat | `com.toyopagroup.picaboo` |

## Xcode setup (required for extensions)

The shield UI extension source lives in:

- `ios/ShieldConfigurationExtension/`
- `ios/ShieldActionExtension/`

Add these targets in Xcode (File → New → Target):

1. **Shield Configuration Extension** — use `ShieldConfigurationExtension.swift` + `Info.plist`
2. **Shield Action Extension** — use `ShieldActionExtension.swift` + `Info.plist`

Enable capabilities on **Runner** and both extensions:

- Family Controls
- App Group: `group.com.girlified.saifeai`
- DNS Settings (Runner only, for `DNSBlockingService`)

Request Family Controls entitlement approval in Apple Developer portal before App Store submission.

## Manual test checklist (physical device)

1. Enable protection on iOS → approve Screen Time / Family Controls
2. Tap **Select Apps in iOS Picker** → choose Instagram
3. Open Instagram → see SaifeAI shield screen
4. Tap **Open SaifeAI** → returns to app protection tab (`saifeai://protection`)
5. Pause protection → Instagram opens normally

## Known limitations

- No per-post keyword blocking on iOS (platform restriction)
- Flutter toggles alone cannot shield apps without picker tokens
- DNS profile may require user approval in iOS Settings
