# ROADMAP.md – Vault Tracker VI (30. 11. – 6. 12. 2026)

6 dní, 2 členovia, cieľ známka A. Špecifikácia je v `CLAUDE.md`.

| Člen | GitHub | Oblasť (čo vlastní a vysvetľuje na obhajobe) |
|---|---|---|
| **A** | `@adamstefanik` | Setup, dátová vrstva, perzistencia, REST + offline, zoznam a detail vaultov, testy dát, APK |
| **B** | `@CLEN_B_GITHUB` ← doplniť | Dizajn systém, pozadie, shell a navigácia, mapa, GPS, notifikácie, Settings, ikona, dokumentácia |

Každý vlastní ucelené vrstvy, takže svoju časť vie vysvetliť do hĺbky.
Oba členovia však musia rozumieť celku. Na konci dňa si 10 minút ukážte, čo kto urobil.

**Kritická cesta:** #1 (setup) blokuje všetko → v pondelok ho treba mať hotový čo najskôr.
#2 a #4 potom bežia paralelne a od utorka sa práca prirodzene delí.

---

## Deň 1 – Po 30. 11. · Milestone „D1 Foundation“

### #1 Project setup: Skip + Xcode + Android build · A · 🔴 blocker
- `skip init` projekt, otvorenie v Xcode, priečinková štruktúra podľa CLAUDE.md §3, `.gitignore`.
- Overiť: app beží v iOS simulátore **aj** v Android emulátore (prázdna obrazovka).
- Testovací target funguje (1 dummy test zelený).
- ✅ Hotové, keď: oba buildy idú, README má prvé kroky spustenia.

### #2 Design system: Theme, fonty, základné komponenty · B
- `Theme` (farby z §7.1), fonty Space Grotesk + JetBrains Mono (iOS + Android), fallbacky.
- Komponenty: `GlassCard`, `Badge`, `Pill`, `PrimaryButton`, `ProgressRing`, `ProgressBar`.
- ✅ Debug náhľad všetkých komponentov vyzerá rovnako na iOS aj Androide.

### #3 Rozmazané pozadie z `/assets` · B
- Vygenerovať `background_blurred` (silnejší blur ako v dizajne, ~40 px) a pridať do Assets.
- `AppBackground` = obrázok + navy overlay `rgba(15,19,30,0.80)`, `.ignoresSafeArea()`.
- ✅ Pozadie je výrazne rozmazané, bez ostrých okrajov, rovnaké na oboch platformách.

### #4 Dátový model + katalóg `api/vaults.json` · A
- Modely podľa §4.2, dekódovanie bundled `api/vaults.json`, odvodené hodnoty (tier číslo, displayStatus).
- ✅ Unit test: JSON sa dekóduje, 8 vaultov, POI sú načítané.

---

## Deň 2 – Ut 1. 12. · Milestone „D2 Core screens“

### #5 App shell: TabView, top bar, navigácia · B
- 3 taby (Vaults / Map / Settings) s aktívnym štýlom, top bar (brand, search, avatar, miesto na GPS badge).
- `NavigationStack` pripravený pre detail.
- ✅ Prepínanie tabov funguje na iOS aj Androide, pozadie je pod všetkým.

### #6 Perzistencia + VaultRepository · A
- `PersistenceService` (Codable JSON v Application Support), `UserState` (robbed, bookmarks, notes, waypoint).
- `VaultRepository`: merge katalógu a UserState, akcie `toggleRobbed`, `toggleBookmark`, `updateNote`, `reset`.
- ✅ Stav prežije reštart appky. Unit testy persistence + merge.

### #7 Vaults screen: dossier, trophy, filtre, karty · A
- Všetko podľa §8.2, výpočty vo `VaultListViewModel` (§4.3), checkbox toggle + haptika.
- ✅ Odškrtnutie okamžite zmení všetky čísla, filtre majú správne počty, prázdny stav filtra.

---

## Deň 3 – St 2. 12. · Milestone „D3 Detail & Map“

### #8 Vault detail – heist terminal · A
- Všetky sekcie §8.4: status, payout + stats, timeline, getaway, **editovateľný intel scratchpad**
  (debounce uloženie), MARK AS ROBBED / UNMARK (potvrdenie), bookmark, `ShareLink`.
- Prázdny stav pre vaulty bez plánu.
- ✅ Úprava poznámky prežije reštart, zmena stavu sa prejaví v zozname aj na mape.

### #9 Map screen: mapa, piny, zoom, search, filtre · B
- Podklad mapy (asset z `/assets` alebo vektor), pan + pinch zoom, `+`/`−`, layer toggle, recenter.
- Projekcia súradníc v `MapViewModel`, piny podľa stavu, callout, search + pills.
- ✅ Piny sedia na pozíciách, filtre a search fungujú, plynulé na Androide.

### #10 Intel drawer (bottom sheet) · B
- Bottom sheet pre vybraný vault (§8.3), CTA „PLAN ROUTE & BREACH →“ otvorí detail, „Waypoint“ uloží cieľ.
- ✅ Funguje na oboch platformách (ak `.sheet` s detentmi na Androide nejde, vlastný drawer).

---

## Deň 4 – Št 3. 12. · Milestone „D4 Advanced features“

### #11 REST sync katalógu + offline režim · A
- `CatalogService`: fetch z raw GitHub URL (§5), timeout, porovnanie `version`, cache na disk.
- Štart z cache → sync na pozadí. Offline banner, pull-to-refresh.
- ✅ Test: zmena `api/vaults.json` na GitHube (vyššia `version`) sa prejaví v appke.
  Režim lietadlo = appka plne funkčná z cache.

### #12 GPS: LocationService + uplink badge · B
- Oprávnenie When-In-Use (iOS plist + Android manifest + runtime), živé súradnice v top bare.
- Zamietnuté / nedostupné → „GPS OFFLINE“, žiadny pád.
- ✅ Na zariadení/emulátore sa zobrazia súradnice, zamietnutie je ošetrené.

### #13 Lokálne notifikácie – pripomienka heist okna · B
- `NotificationService`, žiadosť o oprávnenie, toggle na detaile (iba vaulty s `window`), naplánovanie / zrušenie.
- ✅ Testovacia notifikácia príde na iOS aj Androide (debug tlačidlo s +10 s).

---

## Deň 5 – Pi 4. 12. · Milestone „D5 Polish & Tests“

### #14 Settings screen · B
- Sync now + posledný sync + verzia, notifikácie toggle, stav GPS, Reset progress (potvrdenie), About + disclaimer.
- ✅ Všetky akcie fungujú a sú prepojené s repository a službami.

### #15 Unit testy – dáta a logika · A
- Testy podľa CLAUDE.md §9 pre VaultList, Repository, CatalogService (mock), Persistence.
- ✅ Všetky testy zelené, aspoň ~15 zmysluplných testov.

### #16 Unit testy – mapa a settings · B
- `MapViewModel` (projekcia, filtre, search), `SettingsViewModel` (reset, toggles s mock službami).
- ✅ Testy zelené.

### #17 Ikona aplikácie (iOS + Android) · B
- Vlastná ikona (ružový štít / neon štýl), AppIcon v Xcode + Android launcher icon (adaptive).
- ✅ Ikona je viditeľná na home screene oboch platforiem.

### #18 UX polish + Android QA · A + B (každý vo svojich obrazovkách)
- Loading / empty / error stavy, animácie toggle a trofeje, VoiceOver labely, Dynamic Type sanity check.
- Kompletný prechod appkou v Android emulátore, oprava rozdielov.
- ✅ Žiadny pád, žiadny rozbitý layout na iOS ani Androide.

---

## Deň 6 – So 5. 12. · Milestone „D6 Release“

### #19 Release APK + GitHub Release · A
- Release build Androidu (podpísané APK), test inštalácie na čistom emulátore, GitHub Release `v1.0.0` s APK.
- ✅ APK sa nainštaluje a appka funguje vrátane offline režimu.

### #20 README + DEMO.md + screenshoty · B (A doplní svoje časti)
- README podľa CLAUDE.md §11, screenshoty z iOS aj Androidu, rozdelenie práce.
- DEMO.md: scenár na 4 minúty + otázky a odpovede.
- ✅ Podľa README vie cudzí človek projekt spustiť.

## Ne 6. 12. – Odovzdanie
- Rezerva na opravy (iba bugfixy, žiadne nové funkcie).
- Odovzdať na Moodle: odkaz na repo + APK. Spoločne si prejsť DEMO.md a odskúšať 4 minúty na čas.

---

## Pre Claude Code: vytvorenie issues na GitHube

Ak issues ešte neexistujú, vytvor ich cez `gh` (repo `adamstefanik/gtavi-vault-tracker`):

1. Labels: `member-A` (modrá), `member-B` (ružová), `blocker`, `feature`, `ui`, `data`, `native-api`,
   `tests`, `docs`, `release`.
2. Milestones s due date: D1 Foundation (2026-11-30), D2 Core screens (2026-12-01),
   D3 Detail & Map (2026-12-02), D4 Advanced features (2026-12-03), D5 Polish & Tests (2026-12-04),
   D6 Release (2026-12-05).
3. Pre každé issue #1–#20 vytvor GitHub issue:
   - názov bez čísla (číslo pridelí GitHub, poradie zachovaj),
   - telo = odrážky + riadok „✅ Hotové, keď“ ako checklist (`- [ ]`) + odkaz na sekciu CLAUDE.md,
   - label člena + typové labely, milestone podľa dňa, assignee podľa člena
     (pre člena B, kým nie je doplnený handle, iba label `member-B`),
   - #18 dostane oba labely člena.
4. Voliteľne vytvor GitHub Project (board) „Vault Tracker Roadmap“ so stĺpcami Todo / In progress / Done
   a pridaj doň všetky issues.
5. Na konci vypíš tabuľku: číslo issue, názov, člen, milestone.
