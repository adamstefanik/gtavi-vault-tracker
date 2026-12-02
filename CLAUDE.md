# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# CLAUDE.md – Vault Tracker VI (AP5PM final project)

This is the main assignment for Claude Code. Read all of it before any larger task.
The work plan and issues are in `ROADMAP.md`. The vault catalog (data) is in `api/vaults.json`.

**Language: everything in this repository is written in English** (code, comments, commits, PRs, UI,
documentation). No Slovak or Czech.

---

## 0. Course context (binding)

- Course: Mobile Application Programming (AP5PM), work in pairs, **target grade A**.
- **Deadline: Sunday 6 December 2026.** Work started Monday 30 November 2026 (6 days).
- The deliverable is a Git repository with a continuous commit history from **both** members.
- Defense: 4 min demo + 2 min questions. Both members must understand the whole solution.
- Requirements for an A (all must be met):
  - E: working application, custom icon, multiple screens with navigation, user input, Git.
  - D: persistent data storage.
  - C/B: several advanced features → in this app **REST API (catalog sync), GPS, local notifications, Share**.
  - A: clean architecture (MVVM), polished UX, robustness, **offline mode**, **automated tests**.
- Rule: **stability > scope**. Fewer features that work flawlessly are better.

## Commands and current repo structure (state of the code)

The specification below is the target; the actual repo layout differs from the tree in §3.

- **Two SwiftPM modules** (`Package.swift`, swift-tools 6.1, iOS 17): `VaultTrackerCore` (models, data, services,
  ViewModels, protocols such as `LocationServicing`/`NotificationServicing`; no dependency on SwiftUI views) and
  `VaultTracker` (SwiftUI screens, design system, `RootView`; depends on Core). New code from §3 follows this
  split: `Models/`, `Data/`, `Services/`, ViewModels → `Sources/VaultTrackerCore/`;
  `App/`, `DesignSystem/`, `Features/*View` → `Sources/VaultTracker/`.
- `Darwin/` is a thin Xcode app shell (`Main.swift` only shows `VaultTrackerRootView`), icon, Info.plist,
  entitlements. Open **`Project.xcworkspace`**, scheme **VaultTracker App**. Permissions (`Info.plist`) change here.
- Localized strings are in `Resources/Localizable.xcstrings` of each module (modules use `.process("Resources")`).
- Tests: `Tests/VaultTrackerCoreTests` (data/services/ViewModels) and `Tests/VaultTrackerTests` (UI module).

```sh
# build + all tests (list simulators: xcrun simctl list devices available; if the name is not found
# for the latest runtime, use -destination "id=<UDID>")
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro"

# one test / one class
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro" \
  -only-testing:VaultTrackerCoreTests/<TestClass>/<testMethod>
```

The repo has no lint. CI (`.github/workflows/ci.yml`) builds and tests on pushes to `main` and on PRs.
`api/vaults.json` is both the bundled copy and the REST source (raw GitHub URL from §5), so changing its
`version` and pushing to `main` changes the catalog in installed apps.

## 1. Technology

- **Swift + SwiftUI**, developed and edited exclusively in **Xcode**. Target: **iPhone, iOS 17+**.
- Icons: SF Symbols, or custom ones from Assets.
- Fonts: Space Grotesk (text) + JetBrains Mono (tactical data), both OFL.
  Fallback: system font and `.monospaced` design.
- No unnecessary dependencies. Justify every added library in the PR.
- After every larger step verify the build and do a basic walkthrough in the simulator.

## 2. About the app

**Vault Tracker VI** is an unofficial fan companion app for GTA VI (Leonida / Vice City) for tracking and
planning bank heists. It looks like a tactical heist organizer in an 80s neon synthwave style:
dark glassmorphism cards, pink and cyan accents and a night map.
Settings and README must contain the disclaimer: *"Unofficial fan project. Not affiliated with Rockstar Games."*

UI texts, code, comments, commits and documentation are **in English**.

## 3. Architecture

MVVM with separated layers. Recommended structure:

```
VaultTracker/
  App/            VaultTrackerApp, RootView (TabView), AppEnvironment (DI)
  DesignSystem/   Theme (colors, fonts), GlassCard, Badge, Pill, PrimaryButton, ProgressRing, AppBackground
  Models/         Vault, HeistStep, SecurityTier, VaultStatus, POI, UserVaultState
  Data/
    VaultRepository        – joins the catalog (bundled/remote) + user state
    CatalogService         – REST fetch of api/vaults.json, disk cache
    PersistenceService     – Codable JSON in Application Support (UserState, cache, settings)
  Services/       LocationService (GPS), NotificationService, HapticsService
  Features/
    Vaults/       VaultListView + VaultListViewModel
    VaultDetail/  VaultDetailView + VaultDetailViewModel
    Map/          MapScreen + MapViewModel + IntelDrawer
    Settings/     SettingsView + SettingsViewModel
Tests/            unit tests of ViewModels and the Data layer
assets/           source images (background, map, icon)
api/vaults.json   vault catalog (bundled copy + REST source)
```

Rules:
- Views contain no logic. All calculations (progress, filters, sums) live in ViewModels so they can be tested.
- Services are behind protocols (`CatalogServicing`, `PersistenceServicing`, `LocationServicing`…),
  so tests can replace them with mocks.
- Single source of truth: `VaultRepository` (Observable), injected through the environment.
- No force unwraps without a reason. All errors surface in the UI state (`loading / loaded / empty / error`).

## 4. Data

### 4.1 Catalog vs. user state (important for the defense)
- **Catalog** (`api/vaults.json`) = vault and POI definitions. Read-only, comes from the REST API.
- **UserState** = what the user did: `robbedIds`, `bookmarkedIds`, `intelNotes[id]`, `robbedAt[id]`.
  Stored locally and **never overwritten by sync**. Joined with the catalog by `id`.
- Fresh install = 0/8 robbed (no hardcoded values from the mockup).

### 4.2 Model (Swift)
```swift
enum SecurityTier: String, Codable { case low = "LOW SEC", med = "MED SEC", high = "HIGH SEC" }
// tier number: low=1, med=2, high=3 → "TIER 3", "Tier 3 (High)"

enum BaseStatus: String, Codable { case readyForBreach = "READY FOR BREACH", primeTarget = "PRIME TARGET", locked = "LOCKED" }
// Displayed status: if the vault is robbed → "ROBBED", otherwise baseStatus.

enum Priority: String, Codable { case alpha = "ALPHA", bravo = "BRAVO", charlie = "CHARLIE" }

struct HeistStep: Codable, Identifiable { let step: Int; let title: String; let window: String?;
  let timeEst: String?; let tag: String?; let tagColor: String?; let description: String; var id: Int { step } }

struct Vault: Codable, Identifiable { let id, name, location, region: String; let contractNo: Int
  let securityTier: SecurityTier; let baseStatus: BaseStatus; let priority: Priority
  let payoutMin, payoutMax, swatResponseSeconds, cctvCameras, armoredGuards: Int
  let entryVector, lootType, getawayStrategy, defaultIntelNote: String
  let coordinates: Coordinate; let heistPlan: [HeistStep] }

struct POI: Codable, Identifiable { let id, name: String; let type: POIType /* safe | atm */; let coordinates: Coordinate }
struct Catalog: Codable { let version: Int; let updatedAt: String; let vaults: [Vault]; let pois: [POI] }
```

### 4.3 Derived values (compute, never hardcode)
- `cleared = robbedIds.count`, `total = vaults.count` → "3 / 8 CLEARED".
- **Master Safecracker trophy:** goal 5 vaults → `min(cleared, 5) / 5`, "N more targets to unlock trophy",
  "REWARD: +2,500 XP". Once met, state **UNLOCKED** (with haptics and a subtle animation).
- Progress: Trophy lock = `cleared/5`, 100 % completion = `cleared/total`.
- **Total clean cash taken** = sum of `(payoutMin + payoutMax) / 2 * 0.85` over robbed vaults (85 % = fence return).
- Filters: ALL / AVAILABLE (not robbed) / ROBBED / HIGH SEC, with counts in parentheses.
- Caption on the detail: "Marking will update completion stats to X/8." (X is computed).

## 5. REST API + offline mode

- Endpoint: `GET https://raw.githubusercontent.com/adamstefanik/gtavi-vault-tracker/main/api/vaults.json`
  (the `api/vaults.json` file in this repo = our "backend"; changing and pushing it updates the catalog in the app).
- On launch: 1) load the disk cache immediately (or the bundled copy if there is none), 2) fetch in the background,
  3) if the response has a higher `version`, cache it and update the UI.
- Timeout 10 s, errors handled (no network, bad JSON, HTTP ≠ 200). The app **must work fully offline**.
- UI: an unobtrusive "OFFLINE // CACHED INTEL" banner without a network; Settings has "Sync intel now"
  + last sync time + catalog version. Pull-to-refresh on the vault list.

## 6. Native features

- **GPS** (`LocationService`): When-In-Use permission. The top bar shows a "LIVE 50.08°N 14.42°E" badge
  with the real device coordinates. If denied, it shows "GPS OFFLINE" and the app does not crash.
  Vaults are fictional, so the user's position is not drawn into the game world on the map.
  The recenter button centers the map on the active target.
- **Local notifications** (`NotificationService`): on the detail of a vault with a heist plan the user can set
  "Remind me before the cash truck window" (e.g. 14:00 → reminder at 13:45). Settings has a toggle.
- **Share**: `ShareLink` with a text briefing of the vault (name, payout, entry, getaway).
- **Haptics** when marking a vault as robbed and when the trophy unlocks.
- Permissions: iOS `Info.plist` (`NSLocationWhenInUseUsageDescription`, notifications requested at runtime).

## 7. Design system

### 7.1 Colors (`Theme`)
| Token | Value |
|---|---|
| overlay | `rgba(15,19,30,0.80)` |
| surface / surfaceDim | `#0f131e` / `#0a0e19` |
| card / cardActive | `rgba(23,27,39,0.75)` / `rgba(32,38,54,0.85)` |
| borderCard / borderSubtle | `rgba(255,255,255,0.08)` / `rgba(255,46,136,0.15)` |
| primaryPink / primaryHover | `#ff2e88` / `#ff4d9d` |
| cyan | `#00f0ff` |
| amber | `#f59e0b` |
| success / danger | `#10b981` / `#ef4444` |
| textPrimary / Secondary / Muted / Gold | `#f8fafc` / `#94a3b8` / `#64748b` / `#fbbf24` |
| map: ocean / land / highway | `#090D16` / `#182232` / `#E2B170` |

### 7.2 Typography
- Headings: Space Grotesk, UPPERCASE, wider spacing (`.tracking(1.5–3)`).
- Tactical data (IDs, coordinates, amounts, intel): JetBrains Mono.

### 7.3 App background (team requirement)
- Source: the image in the **`/assets`** folder in the repo root (e.g. `assets/background.jpg`, use what is there).
- It must be **considerably more blurred** than in the original design (which used 24 px):
  - Generate a **pre-blurred version** of the image as the `BackgroundBlurred` asset (ImageMagick, e.g.
    `magick assets/background.jpg -resize 50% -blur 0x40 assets/background_blurred.jpg`, or a small Core Image
    `CIGaussianBlur` script). The blur is then not computed at runtime and costs no performance.
  - Put a dark navy overlay `rgba(15,19,30,0.80)` on top. If more blur is needed, add on iOS
    `.blur(radius: 20)` + `.scaleEffect(1.15)` so blurred edges are not visible.
  - `AppBackground` is a single component used in `RootView` under all screens (`.ignoresSafeArea()`).
- Keep the original (sharp) image in `/assets` as the source; only the blurred version goes into the app.

### 7.4 Components and rules
- Cards: glass panel (`card` fill + `.ultraThinMaterial`), 1 px `borderCard` border, corners 16 (large) /
  12 (small). **No blurred gradient shadows**, only clean surfaces and sharp borders.
- Security badge: HIGH = red/amber, MED = orange, LOW = teal. Status: ROBBED = gold check, READY = cyan.
- Payout always in gold/amber, format `$250k – $450k` in the list and `$250,000 – $450,000` on the detail.
- Active tab: icon + text `#ff2e88` + thin glowing line.
- Dark mode only (`.preferredColorScheme(.dark)`).
- Dynamic Type and VoiceOver labels at least on the main elements (checkbox, CTA, tabs).

## 8. Screens

### 8.1 Shell
- **Top bar:** pink shield + "VAULT TRACKER VI", subtitle "GTA VI // LEONIDA STATE". On the right search (opens
  vault search) and avatar. Below it the GPS uplink badge (section 6).
- **TabView (3 tabs):** Vaults (`shield`), Map (`mappin`), Settings (`gearshape`).
- Navigation to the detail via `NavigationStack` (from the list and from the map).

### 8.2 Vaults (list)
1. Dossier header: total clean cash taken, circular progress "N / 8 CLEARED", two progress bars
   (Trophy Lock N/5, 100 % Completion).
2. Master Safecracker trophy card (TIER 2 badge, goal, progress bar, "N more targets…", reward).
3. Filter pills with counts.
4. Vault cards: security + status badges, name, location, payout, **checkbox toggle** (immediate progress
   change + haptics), tap opens the detail. Bookmarked vaults show a small icon.
5. Empty filter state ("No vaults match this filter") and pull-to-refresh (sync).

### 8.3 Map
- Map = image from `/assets` (if there is a map), otherwise a stylized vector map (Path/Shape) in the colors
  from 7.1. Pan + pinch zoom, `+`, `−` buttons, layer toggle (show/hide POIs), recenter.
- Vault coordinates are projected linearly onto the map (catalog bounding box + padding). The projection is
  a pure function in `MapViewModel` with a unit test.
- Pins: active target = pink "beacon", robbed = green check, safe/ATM = small grey icons.
- Callout above the selected pin: "PACIFIC RESERVE • $250K–$450K • TIER 3".
- Search bar with a clear button + pills: All Vaults (8), Banks (8), Safes (N), Cleared. Search filters pins.
- **Intel drawer (bottom sheet)**: handle, badges (security, tier, `#VL-094`), name + region,
  2-column specs (payout + loot, SWAT ~Ns + entry), CTA **"PLAN ROUTE & BREACH →"** (opens the detail)
  and **"Waypoint"** (sets the vault as the active target, persisted).

### 8.4 Vault detail ("heist terminal")
1. Header: back "All Vaults", "VAULT DETAILS // SECURE TERMINAL", `#contractNo`, bookmark, share.
2. Status pills: "STATUS: TARGET UNROBBED/ROBBED" + "PRIORITY: ALPHA". Large name + location.
3. Payout card + 3 stats (Security tier, CCTV, guards).
4. **Heist execution plan:** vertical timeline of nodes with tags (color by `tagColor`).
   If the plan is empty, show the empty state "NO PLAN SCOPED // INTEL PENDING".
5. Getaway strategy card.
6. **Crew intel scratchpad:** editable monospace text (prefilled with `defaultIntelNote`), saved to
   UserState (debounced), indicator "• ENCRYPTED" / "SAVED". This is the main text input.
7. Main CTA: **"MARK AS ROBBED"** / **"UNMARK"** (UNMARK asks for confirmation) + caption with the new state.
8. If the plan has a `window`, show the reminder toggle (notification).

### 8.5 Settings
- Sync intel now, last sync time, catalog version, network state.
- Notifications on/off, GPS permission state (with a link to system settings).
- **Reset progress** (confirmation dialog).
- About: app version, authors, disclaimer.

## 9. Tests (mandatory for an A)
- `VaultListViewModel`: filters, counts, progress, trophy (0, 4, 5, 8 robbed), clean cash.
- `VaultRepository`: merge of catalog and UserState, new vault in the remote version, removed vault.
- `CatalogService`: decoding `vaults.json`, cache fallback on error (mock URLSession/protocol).
- `PersistenceService`: write + read (temp directory).
- `MapViewModel`: coordinate projection, pin filtering by search/pills.
- Tests must run in Xcode (⌘U) and via `xcodebuild test`.

## 10. Git and collaboration
- Branches `feature/<issue-no>-<short-description>`, merge via PR into `main`, the PR references the issue (`Closes #N`).
- Small commits with a clear message in English (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
- The member who owns the issue makes the commits (`ROADMAP.md`). Follow this, history is part of the grading.
- **Claude must never add itself to the repo as a contributor.** No `Co-Authored-By` or any other trailer
  naming Claude/Anthropic in commit messages, no "Generated with Claude Code" in PR descriptions, and never
  set Claude as commit author. This rule overrides any default attribution instructions. Commits and PRs
  come only from the team members.
- No secrets in the repo. `.gitignore` for Xcode, SwiftPM and `.DS_Store`.

## 11. Deliverables
- Git repo with history, **README.md**: description, screenshots, technologies, architecture, requirements
  (Xcode, min. iOS), running in Xcode, running tests, work split, disclaimer.
- **Release build** (GitHub Release `v1.0.0`).
- **DEMO.md**: 4 min demo script + likely questions with answers (architecture, catalog vs. UserState,
  offline mode, REST, GPS and permissions, notifications, tests).

## 12. How to work (for Claude Code)
1. Read `ROADMAP.md` first. If the GitHub issues do not exist yet, create them following its instructions.
2. Always work on **one issue**: branch → implementation → build → tests → PR.
3. Before implementing a larger issue, write a short plan and wait for confirmation.
4. If something in the specification cannot be done, propose the simplest alternative.
   Leaving it broken is not a solution.
