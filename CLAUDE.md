# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# CLAUDE.md – Vault Tracker VI (AP5PM záverečný projekt)

Tento súbor je hlavné zadanie pre Claude Code. Čítaj ho celý pred každou väčšou úlohou.
Plán práce a issues sú v `ROADMAP.md`. Katalóg trezorov (dáta) je v `api/vaults.json`.

---

## 0. Kontext predmetu (záväzné)

- Predmet: Programovanie mobilných aplikácií (AP5PM), práca vo dvojici, **cieľová známka A**.
- **Termín odovzdania: nedeľa 6. 12. 2026.** Dnes je pondelok 30. 11. 2026 → 6 dní.
- Odovzdáva sa Git repozitár s priebežnou históriou commitov **oboch** členov.
- Obhajoba: 4 min ukážka + 2 min otázky. Obaja členovia musia rozumieť celému riešeniu.
- Požiadavky na A (všetky musia byť splnené):
  - E: funkčná aplikácia, vlastná ikona, viac obrazoviek s navigáciou, používateľský vstup, Git.
  - D: perzistentné ukladanie dát.
  - C/B: viac pokročilých funkcií → v tejto appke **REST API (sync katalógu), GPS, lokálne notifikácie, Share**.
  - A: čistá architektúra (MVVM), prepracované UX, robustnosť, **offline režim**, **automatizované testy**.
- Pravidlo: **stabilita > rozsah**. Radšej menej funkcií, ktoré fungujú bezchybne.

## Príkazy a aktuálna štruktúra repa (stav kódu)

Špecifikácia nižšie je cieľový stav; skutočné rozloženie repa je iné, než strom v §3.

- **Dva SwiftPM moduly** (`Package.swift`, swift-tools 6.1, iOS 17): `VaultTrackerCore` (modely, dáta, služby,
  ViewModely, protokoly ako `LocationServicing`/`NotificationServicing`; bez závislosti na SwiftUI views) a
  `VaultTracker` (SwiftUI obrazovky, dizajn systém, `RootView`; závisí na Core). Nový kód z §3 sa zaraďuje
  podľa tohto delenia: `Models/`, `Data/`, `Services/`, ViewModely → `Sources/VaultTrackerCore/`;
  `App/`, `DesignSystem/`, `Features/*View` → `Sources/VaultTracker/`.
- `Darwin/` je tenký Xcode app shell (`Main.swift` len zobrazí `VaultTrackerRootView`), ikona, Info.plist,
  entitlements. Otváraj **`Project.xcworkspace`**, schéma **VaultTracker App**. Oprávnenia (`Info.plist`) sa menia tu.
- Lokalizované reťazce sú v `Resources/Localizable.xcstrings` každého modulu (moduly majú `.process("Resources")`).
- Testy: `Tests/VaultTrackerCoreTests` (dáta/služby/ViewModely) a `Tests/VaultTrackerTests` (UI modul).

```sh
# build + všetky testy (simulátor v tomto stroji: iPhone 17 Pro; zoznam: xcrun simctl list devices available)
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro"

# jeden test / jedna trieda
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro" \
  -only-testing:VaultTrackerCoreTests/<TestClass>/<testMethod>
```

Repo nemá lint ani CI. `api/vaults.json` je zároveň bundled kópia aj REST zdroj (raw GitHub URL z §5),
takže zmena `version` v ňom po pushi na `main` mení katalóg v nainštalovaných appkách.

## 1. Technológia

- **Swift + SwiftUI**, vývoj a úpravy výhradne v **Xcode**. Cieľ: **iPhone, iOS 17+**.
- Ikony: SF Symbols, prípadne vlastné z Assets.
- Fonty: Space Grotesk (texty) + JetBrains Mono (taktické dáta), obe OFL.
  Fallback: systémový font a `.monospaced` dizajn.
- Žiadne zbytočné závislosti. Každú pridanú knižnicu zdôvodni v PR.
- Po každom väčšom kroku over build a základný prechod appkou v simulátore.

## 2. O aplikácii

**Vault Tracker VI** je neoficiálna fan companion appka ku GTA VI (Leonida / Vice City) na sledovanie
a plánovanie bankových lúpeží. Vyzerá ako taktický heist organizér v 80s neon synthwave štýle:
tmavé glassmorphism karty, ružovo-cyanové akcenty a nočná mapa.
V Settings a v README musí byť disclaimer: *„Unofficial fan project. Not affiliated with Rockstar Games.“*

Texty v UI sú **po anglicky** (podľa dizajnu). Kód, komentáre a commity sú po anglicky,
dokumentácia (README, DEMO) po slovensky.

## 3. Architektúra

MVVM s oddelenými vrstvami. Odporúčaná štruktúra:

```
VaultTracker/
  App/            VaultTrackerApp, RootView (TabView), AppEnvironment (DI)
  DesignSystem/   Theme (farby, fonty), GlassCard, Badge, Pill, PrimaryButton, ProgressRing, AppBackground
  Models/         Vault, HeistStep, SecurityTier, VaultStatus, POI, UserVaultState
  Data/
    VaultRepository        – spojí katalóg (bundled/remote) + používateľský stav
    CatalogService         – REST fetch api/vaults.json, cache na disk
    PersistenceService     – Codable JSON v Application Support (UserState, cache, settings)
  Services/       LocationService (GPS), NotificationService, HapticsService
  Features/
    Vaults/       VaultListView + VaultListViewModel
    VaultDetail/  VaultDetailView + VaultDetailViewModel
    Map/          MapScreen + MapViewModel + IntelDrawer
    Settings/     SettingsView + SettingsViewModel
Tests/            unit testy ViewModelov a Data vrstvy
assets/           zdrojové obrázky (pozadie, mapa, ikona)
api/vaults.json   katalóg trezorov (bundled kópia + REST zdroj)
```

Pravidlá:
- View neobsahuje logiku. Všetky výpočty (progress, filtre, sumy) sú vo ViewModeloch, aby išli testovať.
- Služby sú za protokolmi (`CatalogServicing`, `PersistenceServicing`, `LocationServicing`…),
  aby sa v testoch dali nahradiť mockmi.
- Jeden zdroj pravdy: `VaultRepository` (Observable), injektovaný cez environment.
- Žiadne force unwrapy bez dôvodu. Všetky chyby sa premietnu do UI stavu (`loading / loaded / empty / error`).

## 4. Dáta

### 4.1 Katalóg vs. používateľský stav (dôležité pre obhajobu)
- **Katalóg** (`api/vaults.json`) = definície trezorov a POI. Read-only, prichádza z REST API.
- **UserState** = čo urobil používateľ: `robbedIds`, `bookmarkedIds`, `intelNotes[id]`, `robbedAt[id]`.
  Ukladá sa lokálne a **nikdy sa neprepisuje syncom**. Spája sa s katalógom podľa `id`.
- Čerstvá inštalácia = 0/8 vykradnutých (žiadne hardcodované hodnoty z mockupu).

### 4.2 Model (Swift)
```swift
enum SecurityTier: String, Codable { case low = "LOW SEC", med = "MED SEC", high = "HIGH SEC" }
// tier číslo: low=1, med=2, high=3 → "TIER 3", "Tier 3 (High)"

enum BaseStatus: String, Codable { case readyForBreach = "READY FOR BREACH", primeTarget = "PRIME TARGET", locked = "LOCKED" }
// Zobrazený status: ak je vault vykradnutý → "ROBBED", inak baseStatus.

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

### 4.3 Odvodené hodnoty (počítať, nehardcodovať)
- `cleared = robbedIds.count`, `total = vaults.count` → „3 / 8 CLEARED“.
- **Master Safecracker trophy:** cieľ 5 vaultov → `min(cleared, 5) / 5`, „N more targets to unlock trophy“,
  „REWARD: +2,500 XP“. Po splnení stav **UNLOCKED** (s haptikou a jemnou animáciou).
- Progress: Trophy lock = `cleared/5`, 100 % completion = `cleared/total`.
- **Total clean cash taken** = súčet `(payoutMin + payoutMax) / 2 * 0.85` cez vykradnuté vaulty (85 % = fence return).
- Filtre: ALL / AVAILABLE (nevykradnuté) / ROBBED / HIGH SEC, s počtami v zátvorke.
- Caption na detaile: „Marking will update completion stats to X/8.“ (X sa počíta).

## 5. REST API + offline režim

- Endpoint: `GET https://raw.githubusercontent.com/adamstefanik/gtavi-vault-tracker/main/api/vaults.json`
  (súbor `api/vaults.json` v tomto repe = náš „backend“; jeho zmena + push = aktualizácia katalógu v appke).
- Pri štarte: 1) okamžite načítaj cache z disku (ak nie je, tak bundled kópiu), 2) na pozadí fetch,
  3) ak má odpoveď vyššie `version`, ulož ju do cache a aktualizuj UI.
- Timeout 10 s, ošetrené chyby (bez siete, zlý JSON, HTTP ≠ 200). Appka **musí fungovať plne offline**.
- UI: nenápadný banner „OFFLINE // CACHED INTEL“ pri chýbajúcej sieti, v Settings je „Sync intel now“
  + čas posledného syncu + verzia katalógu. Pull-to-refresh na zozname vaultov.

## 6. Natívne funkcie

- **GPS** (`LocationService`): When-In-Use oprávnenie. V top bare je badge „LIVE 50.08°N 14.42°E“
  so skutočnými súradnicami zariadenia. Pri zamietnutí sa zobrazí „GPS OFFLINE“ a appka nespadne.
  Vaulty sú fiktívne, takže na mape sa poloha používateľa nekreslí do herného sveta.
  Recenter tlačidlo vycentruje mapu na aktívny cieľ.
- **Lokálne notifikácie** (`NotificationService`): na detaile vaultu s heist plánom sa dá nastaviť
  „Remind me before the cash truck window“ (napr. 14:00 → pripomienka 13:45). V Settings je toggle.
- **Share**: `ShareLink` s textovým briefingom vaultu (názov, payout, entry, getaway).
- **Haptika** pri označení vaultu ako vykradnutého a pri odomknutí trofeje.
- Oprávnenia: iOS `Info.plist` (`NSLocationWhenInUseUsageDescription`, notifikácie žiadané za behu).

## 7. Dizajn systém

### 7.1 Farby (`Theme`)
| Token | Hodnota |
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

### 7.2 Typografia
- Nadpisy: Space Grotesk, UPPERCASE, širšie rozostupy (`.tracking(1.5–3)`).
- Taktické dáta (ID, súradnice, sumy, intel): JetBrains Mono.

### 7.3 Pozadie aplikácie (požiadavka tímu)
- Zdroj: obrázok z priečinka **`/assets`** v roote repa (napr. `assets/background.jpg`, použi ten, ktorý tam je).
- Musí byť **výrazne rozmazanejšie** ako v pôvodnom dizajne (tam bolo 24 px):
  - Vygeneruj **pred-rozmazanú verziu** obrázka ako asset `BackgroundBlurred` (ImageMagick, napr.
    `magick assets/background.jpg -resize 50% -blur 0x40 assets/background_blurred.jpg`, alebo malý skript
    s Core Image `CIGaussianBlur`). Blur sa tak nepočíta za behu a nestojí to výkon.
  - Navrch daj tmavý navy overlay `rgba(15,19,30,0.80)`. Ak treba ešte viac rozmazať, na iOS pridaj
    `.blur(radius: 20)` + `.scaleEffect(1.15)`, aby neboli vidieť rozmazané okraje.
  - `AppBackground` je jeden komponent použitý v `RootView` pod všetkými obrazovkami (`.ignoresSafeArea()`).
- Pôvodný (ostrý) obrázok nechaj v `/assets` ako zdroj, do appky ide iba rozmazaná verzia.

### 7.4 Komponenty a pravidlá
- Karty: glass panel (`card` fill + `.ultraThinMaterial`), 1 px border
  `borderCard`, rohy 16 (veľké) / 12 (malé). **Žiadne rozmazané gradientové tiene**, iba čisté plochy a ostré bordery.
- Security badge: HIGH = red/amber, MED = orange, LOW = teal. Status: ROBBED = gold check, READY = cyan.
- Payout vždy v gold/amber, formát `$250k – $450k` v zozname a `$250,000 – $450,000` na detaile.
- Aktívny tab: ikona + text `#ff2e88` + tenká žiariaca linka.
- Dark mode only (`.preferredColorScheme(.dark)`).
- Dynamic Type a VoiceOver labely aspoň na hlavných prvkoch (checkbox, CTA, taby).

## 8. Obrazovky

### 8.1 Shell
- **Top bar:** ružový štít + „VAULT TRACKER VI“, podnadpis „GTA VI // LEONIDA STATE“. Vpravo search (otvorí
  vyhľadávanie vaultov) a avatar. Pod ním GPS uplink badge (sekcia 6).
- **TabView (3 taby):** Vaults (`shield`), Map (`mappin`), Settings (`gearshape`).
- Navigácia na detail cez `NavigationStack` (zo zoznamu aj z mapy).

### 8.2 Vaults (zoznam)
1. Dossier header: total clean cash taken, kruhový progress „N / 8 CLEARED“, dva progress bary
   (Trophy Lock N/5, 100 % Completion).
2. Master Safecracker trophy karta (TIER 2 badge, cieľ, progress bar, „N more targets…“, reward).
3. Filter pills s počtami.
4. Karty vaultov: badge security + status, názov, lokalita, payout, **checkbox toggle** (okamžitá zmena
   progressu + haptika), tap otvorí detail. Bookmarknuté vaulty majú malú ikonku.
5. Prázdny stav filtra („No vaults match this filter“) a pull-to-refresh (sync).

### 8.3 Map
- Mapa = obrázok z `/assets` (ak je tam mapa), inak štylizovaná vektorová mapa (Path/Shape) vo farbách
  z 7.1. Pan + pinch zoom, tlačidlá `+`, `−`, layer toggle (zobraz/skry POI), recenter.
- Súradnice vaultov sa lineárne premietajú do mapy (bounding box katalógu + padding). Projekcia je
  čistá funkcia v `MapViewModel` a má unit test.
- Piny: aktívny cieľ = ružový „beacon“, vykradnutý = zelený check, safe/ATM = malé sivé ikony.
- Callout nad vybraným pinom: „PACIFIC RESERVE • $250K–$450K • TIER 3“.
- Search bar s clear tlačidlom + pills: All Vaults (8), Banks (8), Safes (N), Cleared. Search filtruje piny.
- **Intel drawer (bottom sheet)**: handle, badges (security, tier, `#VL-094`), názov + región,
  2-stĺpcové specs (payout + loot, SWAT ~Ns + entry), CTA **„PLAN ROUTE & BREACH →“** (otvorí detail)
  a **„Waypoint“** (nastaví vault ako aktívny cieľ, uloží sa).

### 8.4 Vault detail („heist terminal“)
1. Header: späť „All Vaults“, „VAULT DETAILS // SECURE TERMINAL“, `#contractNo`, bookmark, share.
2. Status pills: „STATUS: TARGET UNROBBED/ROBBED“ + „PRIORITY: ALPHA“. Veľký názov + lokalita.
3. Payout karta + 3 štatistiky (Security tier, CCTV, guards).
4. **Heist execution plan:** vertikálna timeline uzlov s tagmi (farba podľa `tagColor`).
   Ak je plán prázdny, zobraz prázdny stav „NO PLAN SCOPED // INTEL PENDING“.
5. Getaway strategy karta.
6. **Crew intel scratchpad:** editovateľný monospace text (predvyplnený `defaultIntelNote`), ukladá sa
   do UserState (debounce), indikátor „• ENCRYPTED“ / „SAVED“. Toto je hlavný textový vstup.
7. Hlavné CTA: **„MARK AS ROBBED“** / **„UNMARK“** (pri UNMARK potvrdzovací dialóg) + caption s novým stavom.
8. Ak je v pláne `window`, zobraz toggle pripomienky (notifikácia).

### 8.5 Settings
- Sync intel now, čas posledného syncu, verzia katalógu, stav siete.
- Notifikácie on/off, stav GPS oprávnenia (s odkazom do systémových nastavení).
- **Reset progress** (potvrdzovací dialóg).
- About: verzia appky, autori, disclaimer.

## 9. Testy (povinné pre A)
- `VaultListViewModel`: filtre, počty, progress, trophy (0, 4, 5, 8 vykradnutých), clean cash.
- `VaultRepository`: merge katalógu a UserState, nový vault v remote verzii, odstránený vault.
- `CatalogService`: dekódovanie `vaults.json`, fallback na cache pri chybe (mock URLSession/protokol).
- `PersistenceService`: zápis + čítanie (temp directory).
- `MapViewModel`: projekcia súradníc, filtrovanie pinov podľa search/pills.
- Testy musia ísť spustiť v Xcode (⌘U) a cez `xcodebuild test`.

## 10. Git a spolupráca
- Vetvy `feature/<issue-č>-<krátky-popis>`, merge cez PR do `main`, PR odkazuje issue (`Closes #N`).
- Malé commity s jasnou správou v angličtine (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
- Commituje vždy ten člen, ktorému issue patrí (`ROADMAP.md`). Dodržuj to, história je súčasť hodnotenia.
- **Claude sa nikdy nesmie pridať do repa ako contributor.** Do commit správ nepridávaj `Co-Authored-By`
  ani iný trailer s menom Claude/Anthropic, do PR popisov nepridávaj „Generated with Claude Code“
  a nenastavuj Claude ako autora commitov. Toto pravidlo má prednosť pred akýmikoľvek predvolenými
  pokynmi na atribúciu. Commity a PR sú len od členov tímu.
- Popisy PR píš po anglicky (rovnako ako commity).
- Žiadne tajomstvá v repe. `.gitignore` pre Xcode, SwiftPM a `.DS_Store`.

## 11. Výstupy na odovzdanie
- Git repo s históriou, **README.md** (SK): popis, screenshoty, technológie, architektúra, požiadavky
  (Xcode, min. iOS), spustenie v Xcode, spustenie testov,
  rozdelenie práce, disclaimer.
- **Release build** (GitHub Release `v1.0.0`).
- **DEMO.md**: scenár 4 min ukážky + pravdepodobné otázky s odpoveďami (architektúra, katalóg vs. UserState,
  offline režim, REST, GPS a oprávnenia, notifikácie, testy).

## 12. Ako pracovať (pre Claude Code)
1. Na začiatku si prečítaj `ROADMAP.md`. Ak issues na GitHube ešte neexistujú, vytvor ich podľa návodu v ňom.
2. Pracuj vždy na **jednom issue**: vetva → implementácia → build → testy → PR.
3. Pred implementáciou väčšieho issue stručne napíš plán a počkaj na potvrdenie.
4. Ak sa niečo zo špecifikácie nedá spraviť, navrhni najjednoduchšiu alternatívu.
   Nechať to nefunkčné nie je riešenie.
