![Swift](https://img.shields.io/badge/Swift-6-orange.svg) ![iOS](https://img.shields.io/badge/iOS-17+-black.svg) ![SwiftUI](https://img.shields.io/badge/SwiftUI-MVVM-blue.svg) ![License](https://img.shields.io/badge/license-MIT-blue.svg) ![CI](https://github.com/adamstefanik/gtavi-vault-tracker/actions/workflows/ci.yml/badge.svg)

# Vault Tracker VI

A tactical heist organizer for iPhone for GTA VI, in an 80s neon synthwave style. Track and plan bank heists
in Leonida and Vice City: payouts, heist plans, a map, crew notes and reminders. Course project for
Mobile Application Programming (AP5PM, UTB).

> Unofficial fan project. Not affiliated with Rockstar Games.

## Features

**Vaults**
- Overview of clean cash taken, progress and the Master Safecracker trophy
- ALL / AVAILABLE / ROBBED / HIGH SEC filters with counts
- Mark a vault as robbed, with haptics
- Pull-to-refresh

**Vault detail**
- Payout, security tier, cameras and guards
- Heist plan as a timeline and getaway strategy
- Crew notes saved automatically
- Bookmark, briefing sharing and a reminder 15 minutes before the heist window

**Map**
- Stylized vector map of Leonida with vault, safe and ATM pins
- Pan, pinch zoom, search and filters
- Intel drawer with target details and waypoint

**App**
- GPS badge with the real device position, "GPS OFFLINE" when denied
- Fully working offline mode
- Settings: catalog sync, notifications, GPS state, progress reset

## Data Sources

- **Vault catalog**: [`api/vaults.json`](api/vaults.json) over a GitHub raw URL (REST), 10 s timeout, disk
  cache and a bundled copy. A higher `version` shows up in the UI after sync.
- **User state** (robbed, bookmarks, notes, waypoint, reminders): stored only on the device, never
  overwritten by sync.
- **Location**: CoreLocation, When-In-Use. Shown only as coordinates, never drawn on the game map.

## Tech Stack

- **SwiftUI** + **Observation** (`@Observable`)
- **Swift Concurrency** (async/await)
- **CoreLocation**, **UserNotifications**, `URLSession`, `Codable`
- **SwiftPM**, two modules
- **No external dependencies** (Space Grotesk and JetBrains Mono fonts, OFL)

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

On a physical iPhone choose your own team in Signing & Capabilities. Set a simulator location via
Features → Location → Custom Location.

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
`CatalogService`, `PersistenceService`, map projection and reminders. CI runs them on pushes to `main`
and on every PR.

## Structure

```
gtavi-vault-tracker/
├── Darwin/                     thin Xcode shell (entry point, icon, Info.plist)
├── Sources/
│   ├── VaultTrackerCore/
│   │   ├── Models/
│   │   ├── Data/
│   │   ├── Services/
│   │   └── ViewModels/
│   └── VaultTracker/
│       ├── App/
│       ├── DesignSystem/
│       └── Features/
├── Tests/
├── api/vaults.json             vault catalog (REST source)
├── assets/                     source images
├── scripts/                    background and icon generators
├── DEMO.md                     defense script
├── ROADMAP.md                  work plan
├── LICENSE
└── README.md
```

## Work Split

| Member | Area |
|---|---|
| Adam S. Štefánik ([@adamstefanik](https://github.com/adamstefanik)) | setup, data layer, persistence, REST + offline, vault list and detail, data tests, release |
| Samuel Kouřil ([@godblessamki](https://github.com/godblessamki)) | design system, background, shell and navigation, map, GPS, notifications, Settings, icon, documentation |

## License

[MIT](LICENSE). Made by [Adam S. Štefánik](https://github.com/adamstefanik) and
[Samuel Kouřil](https://github.com/godblessamki).
