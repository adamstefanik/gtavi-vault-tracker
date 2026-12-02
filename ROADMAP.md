# ROADMAP.md – Vault Tracker VI (30 Nov – 6 Dec 2026)

6 days, 2 members, target grade A. The specification is in `CLAUDE.md`.

| Member | GitHub | Area (owns and explains it at the defense) |
|---|---|---|
| **A** | `@adamstefanik` | Setup, data layer, persistence, REST + offline, vault list and detail, data tests, release |
| **B** | `@godblessamki` | Design system, background, shell and navigation, map, GPS, notifications, Settings, icon, documentation |

Each member owns complete layers, so they can explain their part in depth.
Both members must still understand the whole. At the end of each day, show each other what was done for 10 minutes.

**Critical path:** #1 (setup) blocks everything → finish it as early as possible on Monday.
#2 and #4 then run in parallel and from Tuesday the work splits naturally.

---

## Day 1 – Mon 30 Nov · Milestone "D1 Foundation"

### #1 Project setup: Xcode · A · 🔴 blocker
- Project in Xcode, folder structure per CLAUDE.md §3, `.gitignore`.
- Verify: the app runs in the iOS simulator (empty screen).
- The test target works (1 dummy test green).
- ✅ Done when: the build passes, README has the first run instructions.

### #2 Design system: Theme, fonts, base components · B
- `Theme` (colors from §7.1), Space Grotesk + JetBrains Mono fonts, fallbacks.
- Components: `GlassCard`, `Badge`, `Pill`, `PrimaryButton`, `ProgressRing`, `ProgressBar`.
- ✅ A debug preview of all components matches the design.

### #3 Blurred background from `/assets` · B
- Generate `background_blurred` (stronger blur than in the design, ~40 px) and add it to Assets.
- `AppBackground` = image + navy overlay `rgba(15,19,30,0.80)`, `.ignoresSafeArea()`.
- ✅ The background is clearly blurred, with no sharp edges.

### #4 Data model + catalog `api/vaults.json` · A
- Models per §4.2, decoding the bundled `api/vaults.json`, derived values (tier number, displayStatus).
- ✅ Unit test: the JSON decodes, 8 vaults, POIs are loaded.

---

## Day 2 – Tue 1 Dec · Milestone "D2 Core screens"

### #5 App shell: TabView, top bar, navigation · B
- 3 tabs (Vaults / Map / Settings) with active style, top bar (brand, search, avatar, space for the GPS badge).
- `NavigationStack` ready for the detail.
- ✅ Tab switching works, the background is under everything.

### #6 Persistence + VaultRepository · A
- `PersistenceService` (Codable JSON in Application Support), `UserState` (robbed, bookmarks, notes, waypoint).
- `VaultRepository`: merge of catalog and UserState, actions `toggleRobbed`, `toggleBookmark`, `updateNote`, `reset`.
- ✅ State survives an app restart. Persistence + merge unit tests.

### #7 Vaults screen: dossier, trophy, filters, cards · A
- Everything per §8.2, calculations in `VaultListViewModel` (§4.3), checkbox toggle + haptics.
- ✅ Checking off immediately changes all numbers, filters have correct counts, empty filter state.

---

## Day 3 – Wed 2 Dec · Milestone "D3 Detail & Map"

### #8 Vault detail – heist terminal · A
- All sections of §8.4: status, payout + stats, timeline, getaway, **editable intel scratchpad**
  (debounced save), MARK AS ROBBED / UNMARK (confirmation), bookmark, `ShareLink`.
- Empty state for vaults without a plan.
- ✅ An edited note survives a restart, a status change shows in the list and on the map.

### #9 Map screen: map, pins, zoom, search, filters · B
- Map base (asset from `/assets` or vector), pan + pinch zoom, `+`/`−`, layer toggle, recenter.
- Coordinate projection in `MapViewModel`, pins by state, callout, search + pills.
- ✅ Pins sit at their positions, filters and search work, pan and zoom are smooth.

### #10 Intel drawer (bottom sheet) · B
- Bottom sheet for the selected vault (§8.3), CTA "PLAN ROUTE & BREACH →" opens the detail, "Waypoint" saves the target.
- ✅ The drawer works for every vault, both CTAs do what they should.

---

## Day 4 – Thu 3 Dec · Milestone "D4 Advanced features"

### #11 REST catalog sync + offline mode · A
- `CatalogService`: fetch from the raw GitHub URL (§5), timeout, `version` comparison, disk cache.
- Start from cache → background sync. Offline banner, pull-to-refresh.
- ✅ Test: a change of `api/vaults.json` on GitHub (higher `version`) shows up in the app.
  Airplane mode = the app is fully functional from cache.

### #12 GPS: LocationService + uplink badge · B
- When-In-Use permission (Info.plist + runtime request), live coordinates in the top bar.
- Denied / unavailable → "GPS OFFLINE", no crash.
- ✅ Coordinates show on a device/simulator, denial is handled.

### #13 Local notifications – heist window reminder · B
- `NotificationService`, permission request, toggle on the detail (only vaults with `window`), schedule / cancel.
- ✅ A test notification arrives (debug button with +10 s).

---

## Day 5 – Fri 4 Dec · Milestone "D5 Polish & Tests"

### #14 Settings screen · B
- Sync now + last sync + version, notifications toggle, GPS state, Reset progress (confirmation), About + disclaimer.
- ✅ All actions work and are wired to the repository and services.

### #15 Unit tests – data and logic · A
- Tests per CLAUDE.md §9 for VaultList, Repository, CatalogService (mock), Persistence.
- ✅ All tests green, at least ~15 meaningful tests.

### #16 Unit tests – map and settings · B
- `MapViewModel` (projection, filters, search), `SettingsViewModel` (reset, toggles with mock services).
- ✅ Tests green.

### #17 App icon · B
- Custom icon (pink shield / neon style), AppIcon in Xcode.
- ✅ The icon is visible on the home screen.

### #18 UX polish + QA · A + B (each on their own screens)
- Loading / empty / error states, toggle and trophy animations, VoiceOver labels, Dynamic Type sanity check.
- Full walkthrough on an iPhone/simulator (small and large display), bug fixing.
- ✅ No crash, no broken layout.

---

## Day 6 – Sat 5 Dec · Milestone "D6 Release"

### #19 Release build + GitHub Release · A
- Release build in Xcode, install test on a clean simulator or iPhone, GitHub Release `v1.0.0`.
- ✅ The app installs and works, including offline mode.

### #20 README + DEMO.md + screenshots · B (A adds their parts)
- README per CLAUDE.md §11, screenshots, work split.
- DEMO.md: 4 minute script + questions and answers.
- ✅ A stranger can run the project using the README.

## Sun 6 Dec – Submission
- Buffer for fixes (bugfixes only, no new features).
- Submit on Moodle: link to the repo. Go through DEMO.md together and rehearse the 4 minutes with a timer.

---

## For Claude Code: creating the issues on GitHub

If the issues do not exist yet, create them with `gh` (repo `adamstefanik/gtavi-vault-tracker`):

1. Labels: `blocker`, `feature`, `ui`, `data`, `native-api`,
   `tests`, `docs`, `release`.
2. Milestones with due date: D1 Foundation (2026-11-30), D2 Core screens (2026-12-01),
   D3 Detail & Map (2026-12-02), D4 Advanced features (2026-12-03), D5 Polish & Tests (2026-12-04),
   D6 Release (2026-12-05).
3. For each issue #1–#20 create a GitHub issue:
   - title without the number (GitHub assigns it, keep the order),
   - body = bullets + the "✅ Done when" line as a checklist (`- [ ]`) + a link to the CLAUDE.md section,
   - type labels, milestone by day, assignee by member.
4. Optionally create a GitHub Project (board) "Vault Tracker Roadmap" with columns Todo / In progress / Done
   and add all issues to it.
5. At the end print a table: issue number, title, member, milestone.
