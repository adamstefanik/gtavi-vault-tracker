![Swift](https://img.shields.io/badge/Swift-6-orange.svg) ![iOS](https://img.shields.io/badge/iOS-17+-black.svg) ![SwiftUI](https://img.shields.io/badge/SwiftUI-MVVM-blue.svg) ![License](https://img.shields.io/badge/license-MIT-blue.svg) ![CI](https://github.com/adamstefanik/gtavi-vault-tracker/actions/workflows/ci.yml/badge.svg)

Unofficial fan project. Not affiliated with Rockstar Games.

# Vault Tracker

Heist organizer for iOS platform for Grand Theft Auto VI.

## Features

**Vaults**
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
