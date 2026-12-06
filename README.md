![Swift](https://img.shields.io/badge/Swift-6-orange.svg) ![iOS](https://img.shields.io/badge/iOS-17+-black.svg) ![SwiftUI](https://img.shields.io/badge/SwiftUI-MVVM-blue.svg) ![License](https://img.shields.io/badge/license-MIT-blue.svg) ![CI](https://github.com/adamstefanik/gtavi-vault-tracker/actions/workflows/ci.yml/badge.svg)

Unofficial fan project. Not affiliated with Rockstar Games.

# Vault Tracker

A tactical heist organizer for iPhone for GTA VI, in a Vice City neon style. Track and plan bank heists in
Leonida and Vice City: payouts, a heist briefing for every vault, a map and crew notes. Course project for
Mobile Application Programming (AP5PM, UTB).

> Unofficial fan project. Not affiliated with Rockstar Games.

<p align="center">
  <img src="assets/screenshots/vaults.png" width="230" alt="Vault list">
  <img src="assets/screenshots/detail.png" width="230" alt="Vault detail">
  <img src="assets/screenshots/map-drawer.png" width="230" alt="Map with the intel drawer">
</p>

## Features

### Vaults
Overview of the 8 bank vaults with the clean cash taken, progress and the Maximum Withdrawal trophy. Mark a vault
as robbed with a haptic tap and refresh the catalog with pull-to-refresh.

<img src="assets/screenshots/vaults.png" width="260" alt="Vault list">

### Vault detail
A zoomed-in map with the bank, the estimated payout and the loot, then the **heist briefing**: an article with a
general playbook (how to get into the vault, robbery strategy, escape) and a 6-step plan for this vault with
the time window, the entry point and the expected heat. Crew notes are saved automatically.

<p>
  <img src="assets/screenshots/detail.png" width="260" alt="Vault detail">
  <img src="assets/screenshots/detail-plan.png" width="260" alt="Heist briefing with the plan">
</p>

### Map
Map of Leonida with a pin for each vault. Pan, pinch zoom, +/− buttons and a fit-to-screen button. Tapping a pin
shows a callout and opens the intel drawer with the payout, SWAT response time and the back entry.

<p>
  <img src="assets/screenshots/map.png" width="260" alt="Map of Leonida">
  <img src="assets/screenshots/map-drawer.png" width="260" alt="Pin selected with the intel drawer">
</p>

### Settings
Catalog sync with the network state, the last sync and the catalog version, a progress reset and the app info.

<img src="assets/screenshots/settings.png" width="260" alt="Settings">

### App
- Fully working offline mode, with a banner when the catalog could not be refreshed
- Vice City look: Bungee, Chakra Petch and JetBrains Mono fonts and a blurred neon background
- **Liquid Glass** on floating elements (tab bar, header buttons, map controls, callout, intel drawer, buttons)
  on iOS 26, with the flat translucent look as a fallback on iOS 17-25
- Dynamic Type, VoiceOver labels and Reduce Motion support

## Data Sources

- **Vault catalog**: [`api/vaults.json`](api/vaults.json) over a GitHub raw URL (REST), 10 s timeout, disk
  cache and a bundled copy. A higher `version` shows up in the UI after sync.
- **User state** (robbed, notes): stored only on the device, never
  overwritten by sync.

## Tech Stack

- **SwiftUI** + **Observation** (`@Observable`)
- **Swift Concurrency** (async/await)
- **SwiftPM**, two modules
- **No external dependencies** (Bungee, Chakra Petch and JetBrains Mono fonts, OFL)

## Architecture

MVVM with separated layers:

- `VaultTrackerCore` (no SwiftUI): models, data, services and ViewModels.
- `VaultTracker`: SwiftUI screens and the design system.
- Views contain no logic, calculations live in ViewModels.
- Services are behind protocols, tests replace them with mocks.
- `VaultRepository` is the single source of truth and joins the catalog with the user state by `id`.
- Persistence is Codable JSON in Application Support.

## Requirements

- Xcode 26.3+
- iOS 17+ (iPhone)

## How to Run

**Xcode**
1. Clone the repository.
2. Open `Project.xcworkspace`.
3. Select the *VaultTracker App* scheme and an iPhone simulator, then press ⌘R.

On a physical iPhone choose your own team in Signing & Capabilities.

**Release build for the simulator**
1. Download the zip from [Releases](https://github.com/adamstefanik/gtavi-vault-tracker/releases) and unpack it.
2. Start an iPhone simulator.
3. Install and launch the app:

```sh
xcrun simctl install booted VaultTracker.app
xcrun simctl launch booted com.vaulttracker.vi
```

## Tests

⌘U in Xcode, or from the terminal:

```sh
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro"
```

`xcrun simctl list devices available` lists the simulators. Tests cover the ViewModels, the repository,
`CatalogService`, `PersistenceService`, map projection. CI runs them on pushes to `main`
and on every PR.

## Structure

```
gtavi-vault-tracker/
├── Darwin/                     
├── Sources/
│   ├── VaultTrackerCore/
│   │   ├── Models/
│   │   ├── Data/
│   │   └── ViewModels/
│   └── VaultTracker/
│       ├── App/
│       ├── DesignSystem/
│       └── Features/
├── Tests/
├── api/vaults.json             
├── assets/                     
├── scripts/                    
├── DEMO.md                     
├── LICENSE
└── README.md
```

## License

[MIT](LICENSE). Made by [Adam S. Štefánik](https://github.com/adamstefanik) and
[Samuel Kouřil](https://github.com/godblessamki).
