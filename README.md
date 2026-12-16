<p>
  <img src="assets/screenshots/vault-tab.png" width="230" alt="Vault list">
  <img src="assets/screenshots/map-tab.png" width="230" alt="Vault detail">
  <img src="assets/screenshots/bank-tab.png" width="230" alt="Map with the intel drawer">
</p>

![Swift](https://img.shields.io/badge/Swift-6-orange.svg) ![iOS](https://img.shields.io/badge/iOS-17+-black.svg) ![SwiftUI](https://img.shields.io/badge/SwiftUI-MVVM-blue.svg) ![License](https://img.shields.io/badge/license-MIT-blue.svg) ![CI](https://github.com/adamstefanik/gtavi-vault-tracker/actions/workflows/ci.yml/badge.svg)

Unofficial fan project. Not affiliated with Rockstar Games.

# Vault Tracker

Heist organizer for iOS platform for Grand Theft Auto VI.


## Features

- Progress and the Maximum Withdrawal trophy
- Mark a vault as robbed
- Map of Leonida with a pin for each of the 8 bank vaults
- Heist plan and getaway strategy
- Fully working offline mode
- Settings: catalog sync, progress reset

## Data Sources

- **Vault catalog**: [`api/vaults.json`](api/vaults.json) over a GitHub raw URL (REST), 10 s timeout, disk
  cache and a bundled copy. A higher `version` shows up in the UI after sync.
- **User state** (robbed, notes): stored only on the device, never
  overwritten by sync.

## Tech Stack

- **SwiftUI** + **Observation** (`@Observable`)
- **Swift Concurrency**
- **SwiftPM**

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
- iOS 17+

## How to Run

**Xcode**
1. Clone the repository.
2. Open `Project.xcworkspace`.
3. Select the *VaultTracker App* scheme and an iPhone simulator, then press ⌘R or manually click Run button.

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

## Who did what

| Layer | Adam | Samuel |
|---|---|---|
| **Core / Models** | `Vault`, `Catalog`, `UserState`, `AppInfo` | `HeistPlaybook` |
| **Core / Data** | `VaultRepository`, `CatalogService`, `PersistenceService`, `BundledCatalog` | |
| **Core / ViewModels** | `VaultListViewModel`, `VaultDetailViewModel` | `AppShellViewModel`, `MapViewModel`, `MapGeometry`, `SettingsViewModel` |
| **Core / Resources** | `vaults.json` (shared edits) | |
| **UI / App** | `RootView`, `VaultTrackerApp` | `AppTabBar`, `TopBar`, `SaveErrorBanner`, `DebugLaunchOptions` |
| **UI / Vaults** | `VaultListView`, `InterimStyle` | |
| **UI / Vault detail** | `VaultDetailView`, `VaultLocationCard` | `HeistBriefingView` |
| **UI / Map** | `MapBackdrop` | `MapScreen`, `MapPinView`, `IntelDrawer` |
| **UI / Settings** | | `SettingsView` |
| **UI / Design system** | | all |

## License

[MIT](LICENSE). Made by [Adam S. Štefánik](https://github.com/adamstefanik) and
[Samuel Kouřil](https://github.com/godblessamki).
