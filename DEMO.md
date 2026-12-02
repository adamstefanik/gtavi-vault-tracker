# DEMO – scenár obhajoby (4 min + 2 min otázky)

Príprava: čistá inštalácia v simulátore *iPhone 17 Pro*, poloha 50.08, 14.42, povolená poloha, sieť zapnutá.
Záloha: nahrané video / screenshoty z `docs/screenshots`, ak zlyhá simulátor.

## Scenár (≈ 4 min)

| Čas | Kto | Čo ukázať |
|---|---|---|
| 0:00–0:30 | A | Štart: bundled katalóg sa zobrazí okamžite, 0/8 CLEARED (nič nie je hardcodované). Čo je appka. |
| 0:30–1:15 | A | Vaults: filtre s počtami, označiť 3 vaulty (checkbox + haptika), progress a trofej sa menia. Pull-to-refresh. |
| 1:15–2:00 | A | Detail: heist plán, poznámky tímu (ukladanie „SAVED“), bookmark, Share, MARK / UNMARK s potvrdením. |
| 2:00–2:30 | B | Pripomienka pred oknom (zapnúť, 13:45 pre okno 14:00) a GPS badge so skutočnou polohou. |
| 2:30–3:15 | B | Mapa: pan a pinch zoom, search, filtre, pin → callout → Intel drawer, Waypoint, PLAN ROUTE & BREACH. |
| 3:15–3:45 | B | Settings: Sync intel now, verzia katalógu, stav GPS a notifikácií, Reset progress. Offline: letový režim → banner „OFFLINE // CACHED INTEL“, appka beží. |
| 3:45–4:00 | A+B | Zhrnutie: MVVM, testy, offline, nativné funkcie. |

## Pravdepodobné otázky

**Aká je architektúra?** MVVM. View len zobrazuje, logika je vo ViewModeloch (`@Observable`). Služby sú za
protokolmi, `VaultRepository` je jediný zdroj pravdy a vkladá sa cez environment.

**Prečo dva moduly?** `VaultTrackerCore` nezávisí od SwiftUI (modely, dáta, služby, ViewModely), takže sa
testuje rýchlo a bez UI. `VaultTracker` obsahuje obrazovky a dizajn systém. `Darwin` je len Xcode shell.

**Katalóg vs. UserState?** Katalóg sú read-only definície vaultov z REST/bundle. UserState je to, čo
urobil používateľ (vykradnuté, poznámky, bookmarky, waypoint, pripomienky), ukladá sa lokálne a spája sa
podľa `id`. Sync ho nikdy neprepíše.

**Čo ak vault z katalógu zmizne alebo pribudne?** Nový sa zobrazí ako nevykradnutý. Zmiznutý sa nezapočíta
a neukazuje, no jeho stav zostane uložený a vráti sa, ak sa vault v katalógu objaví znova (test v
`VaultRepositoryTests`).

**Ako funguje offline režim?** Pri štarte sa použije novšia verzia z cache alebo bundle, fetch beží na
pozadí s timeoutom 10 s. Zlyhanie (bez siete, zlý JSON, HTTP ≠ 200) sa ošetrí, zobrazí sa banner a appka beží.

**Ako funguje REST a verzovanie?** `GET` na raw GitHub URL súboru `api/vaults.json`. Odpoveď sa použije
len ak má vyššie `version`. Zmena súboru a push do `main` teda aktualizuje katalóg v appkách.

**GPS a oprávnenia?** `LocationService` za protokolom, When-In-Use. Pri zamietnutí „GPS OFFLINE“ a odkaz
do nastavení, appka nepadá. Poloha sa nekreslí do mapy, lebo vaulty sú vo fiktívnom svete.

**Notifikácie?** `NotificationService` + `ReminderCenter`. Pripomienka je denná, 15 minút pred začiatkom
okna z heist plánu (14:00 → 13:45, funguje aj cez polnoc). Oprávnenie sa žiada až pri zapnutí.

**Perzistencia?** Codable JSON v Application Support. Poznámky sa ukladajú s debounce. Poškodený súbor sa
zálohuje a appka štartuje s prázdnym stavom. Chyba zápisu sa zobrazí bannerom.

**Ako sa testuje?** Unit testy ViewModelov, repozitára, `CatalogService` (mock `URLSession`), perzistencie
(dočasný adresár), projekcie mapy a pripomienok; `⌘U` alebo `xcodebuild test`.

**Ako funguje projekcia mapy?** Čistá funkcia: súradnice vaultov sa lineárne premietnu do bounding boxu
katalógu s paddingom (`GeoBounds.project` v `MapGeometry.swift`), má unit testy.

## Čo ešte doplniť pred obhajobou
- A doplní vlastné poznámky k dátovej vrstve a zoznamu (poradie a čas si upraviť podľa seba).
- Prejsť scenár naživo aspoň raz na čistej inštalácii.
