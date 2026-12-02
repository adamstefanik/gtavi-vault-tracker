# DEMO – defense script (4 min + 2 min questions)

Setup: clean install on the *iPhone 17 Pro* simulator, location 50.08, 14.42, location allowed, network on.
Run a Debug build from Xcode (the test reminder button exists only there).
Backup: recorded video / screenshots from `docs/screenshots` in case the simulator fails.

## Script (≈ 4 min)

| Time | Who | What to show |
|---|---|---|
| 0:00–0:30 | A | Launch: the bundled catalog appears immediately, 0/8 CLEARED (nothing is hardcoded). What the app is. |
| 0:30–1:15 | A | Vaults: filters with counts, mark 3 vaults (checkbox + haptics), progress and trophy change. Pull-to-refresh. |
| 1:15–2:00 | A | Detail: heist plan, crew notes ("SAVED"), bookmark, Share, MARK / UNMARK with confirmation. |
| 2:00–2:30 | B | Reminder before the window (switch on, 13:45 for a 14:00 window) and the GPS badge with the real position. |
| 2:30–3:15 | B | Map: pan and pinch zoom, search, filters, pin → callout → Intel drawer, Waypoint, PLAN ROUTE & BREACH. |
| 3:15–3:45 | B | Settings: Sync intel now, catalog version, GPS and notification state, Reset progress. Offline: airplane mode → "OFFLINE // CACHED INTEL" banner, the app keeps working. |
| 3:45–4:00 | A+B | Summary: MVVM, tests, offline, native features. |

## Likely questions

**What is the architecture?** MVVM. Views only display, logic lives in ViewModels (`@Observable`). Services are
behind protocols, `VaultRepository` is the single source of truth and is injected through the environment.

**Why two modules?** `VaultTrackerCore` does not depend on SwiftUI (models, data, services, ViewModels), so it is
tested quickly and without UI. `VaultTracker` holds the screens and the design system. `Darwin` is only the Xcode shell.

**Catalog vs. UserState?** The catalog is the read-only vault definitions from REST/bundle. UserState is what the
user did (robbed, notes, bookmarks, waypoint, reminders); it is stored locally and joined by `id`.
Sync never overwrites it.

**What if a vault disappears from the catalog or a new one appears?** A new one shows as not robbed. A removed one
is not counted or shown, but its state stays stored and returns if the vault reappears (test in
`VaultRepositoryTests`).

**How does offline mode work?** On launch the newer of the cached and bundled versions is used, the fetch runs in
the background with a 10 s timeout. Failures (no network, bad JSON, HTTP ≠ 200) are handled, a banner is shown
and the app keeps running.

**How do REST and versioning work?** `GET` on the raw GitHub URL of `api/vaults.json`. The response is used only
if its `version` is higher. So changing the file and pushing to `main` updates the catalog in the apps.

**GPS and permissions?** `LocationService` behind a protocol, When-In-Use. If denied: "GPS OFFLINE" and a link to
Settings, no crash. The position is not drawn on the map because the vaults are in a fictional world.

**Notifications?** `NotificationService` + `ReminderCenter`. The reminder is daily, 15 minutes before the start of
the window from the heist plan (14:00 → 13:45, also works across midnight). Permission is requested only when
the reminder is switched on.

**Persistence?** Codable JSON in Application Support. Notes are saved with a debounce. A damaged user state file
is backed up and the app starts with an empty state. A write error is shown in a banner.

**How is it tested?** Unit tests of ViewModels, the repository, `CatalogService` (stubbed HTTP client),
persistence (temp directory), map projection and reminders; `⌘U` or `xcodebuild test`.

**How does the map projection work?** A pure function: vault coordinates are projected linearly into the catalog's
bounding box with padding (`GeoBounds.project` in `MapGeometry.swift`), covered by unit tests.

## Still to do before the defense
- A adds their own notes on the data layer and the list (adjust order and timing).
- Rehearse the script live at least once on a clean install.
