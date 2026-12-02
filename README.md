# Vault Tracker VI

![CI](https://github.com/adamstefanik/gtavi-vault-tracker/actions/workflows/ci.yml/badge.svg)

Neoficiálna fan companion appka pre iPhone na sledovanie a plánovanie bankových lúpeží v GTA VI
(Leonida / Vice City). Taktický heist organizér v štýle 80s neon synthwave: tmavé glassmorphism karty,
ružovo-cyanové akcenty a nočná mapa. Projekt do predmetu AP5PM (UTB).

> Unofficial fan project. Not affiliated with Rockstar Games.

| Vaults | Detail | Mapa | Settings |
|---|---|---|---|
| ![Vaults](docs/screenshots/vaults.png) | ![Detail](docs/screenshots/detail.png) | ![Mapa](docs/screenshots/map.png) | ![Settings](docs/screenshots/settings.png) |

## Funkcie

- **Zoznam vaultov** s dossier hlavičkou (čistá hotovosť, progress, trofej Master Safecracker), filtrami
  ALL / AVAILABLE / ROBBED / HIGH SEC, označením „vykradnuté“ s haptikou a pull-to-refresh.
- **Detail („heist terminal“)**: payout, heist plán ako timeline, getaway, poznámky tímu (ukladajú sa
  automaticky), bookmark, **Share** briefingu a pripomienka pred oknom heistu.
- **Mapa**: štylizovaná vektorová mapa Leonidy, piny (cieľ, vykradnuté, safe/ATM), pan + pinch zoom,
  vyhľadávanie, filtre, spodný **Intel drawer** a nastavenie waypointu.
- **Settings**: sync katalógu, stav siete, notifikácie, stav GPS oprávnenia, reset progresu, o aplikácii.
- **GPS uplink badge** so skutočnou polohou zariadenia (When-In-Use), pri zamietnutí „GPS OFFLINE“.
- **Lokálne notifikácie**: pripomienka 15 minút pred začiatkom okna heistu.
- **REST sync katalógu** a plne funkčný **offline režim**.

## Technológie

Swift 6, SwiftUI, Observation (`@Observable`), SwiftPM, CoreLocation, UserNotifications, Foundation
(`URLSession`, `Codable`). Žiadne externé závislosti. Fonty Space Grotesk a JetBrains Mono (OFL).
Cieľ: iPhone, iOS 17+, iba tmavý režim.

## Architektúra

MVVM s oddelenými vrstvami, rozdelená do dvoch SwiftPM modulov:

```
Darwin/                    tenký Xcode shell (vstupný bod, ikona, Info.plist)
Sources/VaultTrackerCore/  bez SwiftUI: modely, dáta, služby, ViewModely
  Models/                  Vault, Catalog, UserState, AppSettings, ReminderTime
  Data/                    VaultRepository, CatalogService, PersistenceService, BundledCatalog
  Services/                LocationService, NotificationService, ReminderCenter (za protokolmi)
  ViewModels/              VaultList, VaultDetail, Map, Settings, AppShell, LocationBadge
Sources/VaultTracker/      SwiftUI obrazovky a dizajn systém (závisí na Core)
  App/  DesignSystem/  Features/{Vaults,VaultDetail,Map,Settings}
```

- **View neobsahuje logiku.** Výpočty (progress, filtre, sumy, projekcia mapy) sú vo ViewModeloch.
- **Služby sú za protokolmi** (`CatalogServicing`, `PersistenceServicing`, `LocationServicing`,
  `NotificationServicing`), takže ich testy nahrádzajú mockmi.
- **`VaultRepository`** je jediný zdroj pravdy (`@Observable`), vkladá sa cez environment.
- **Katalóg vs. používateľský stav**: katalóg (`api/vaults.json`) je read-only definícia vaultov a POI.
  `UserState` (vykradnuté, bookmarky, poznámky, waypoint, pripomienky) sa ukladá lokálne, spája sa
  s katalógom podľa `id` a **sync ho nikdy neprepíše**. Nastavenia appky (`AppSettings`) sú samostatné.
- **Perzistencia**: Codable JSON v Application Support (`user-state.json`, `settings.json`,
  `catalog.json`, `last-sync.json`). Poškodený súbor sa zálohuje a appka štartuje s prázdnym stavom.

## REST a offline režim

- Endpoint: `https://raw.githubusercontent.com/adamstefanik/gtavi-vault-tracker/main/api/vaults.json`
  (súbor `api/vaults.json` v tomto repozitári je zároveň „backend“ aj bundled kópia).
- Pri štarte sa okamžite načíta novší z diskovej cache a bundled katalógu, na pozadí prebehne fetch
  (timeout 10 s). Ak má odpoveď vyššiu `version`, uloží sa do cache a UI sa aktualizuje.
- Chyby (bez siete, zlý JSON, HTTP ≠ 200) sa neprejavia pádom: appka beží ďalej z cache a zobrazí
  banner „OFFLINE // CACHED INTEL“.

## Oprávnenia

- Poloha (When-In-Use): `NSLocationWhenInUseUsageDescription` v `Darwin/VaultTracker.xcconfig`.
  Pri zamietnutí sa zobrazí „GPS OFFLINE“ a v Settings odkaz do systémových nastavení.
- Notifikácie sa žiadajú až za behu, pri zapnutí pripomienky.

## Požiadavky

- macOS, Xcode (overené na 26.3), iOS 17+

## Spustenie

Otvor `Project.xcworkspace`, vyber schému *VaultTracker App* a iPhone simulátor, spusti ⌘R.
Na fyzickom iPhone treba v Signing & Capabilities zvoliť vlastný tím.
Súradnice v simulátore: Features → Location → Custom Location (napr. 50.08, 14.42).

## Testy

⌘U v Xcode, alebo z terminálu (zoznam simulátorov: `xcrun simctl list devices available`):

```sh
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro"

# jedna trieda / jeden test
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro" \
  -only-testing:VaultTrackerCoreTests/MapViewModelTests
```

Build a všetky testy (aj Release konfigurácia) beží automaticky v GitHub Actions (`.github/workflows/ci.yml`) pri každom pushi do `main` a v každom PR.

Testy pokrývajú ViewModely, repozitár (merge katalógu a stavu), `CatalogService` (mock `URLSession`,
fallback na cache), `PersistenceService` (dočasný adresár), projekciu mapy a pripomienky.

## Štruktúra repozitára

- `Darwin`: Xcode projekt, vstupný bod appky, ikona
- `Sources/VaultTracker`, `Sources/VaultTrackerCore`: kód podľa architektúry vyššie
- `Tests`: unit testy
- `api/vaults.json`: katalóg vaultov (REST zdroj)
- `assets`: zdrojové obrázky, `scripts`: generátory pozadia a ikony, `docs/screenshots`: obrázky do README
- `ROADMAP.md`, `DEMO.md`: plán práce a scenár obhajoby

## Rozdelenie práce

| Člen | Oblasť |
|---|---|
| Adam Š. (`@adamstefanik`) | setup, dátová vrstva, perzistencia, REST + offline, zoznam a detail vaultov, testy dát, release |
| Samuel K. (`@godblessamki`) | dizajn systém, pozadie, shell a navigácia, mapa, GPS, notifikácie, Settings, ikona, dokumentácia |

História commitov obsahuje príspevky oboch členov.
