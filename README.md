# Vault Tracker VI

Neoficiálna fan companion appka pre iPhone na sledovanie a plánovanie bankových lúpeží (Swift + SwiftUI).

> Unofficial fan project. Not affiliated with Rockstar Games.

## Požiadavky

- macOS, Xcode (overené na 27.2), iOS 17+

## Spustenie

Otvor `Project.xcworkspace`, vyber schému *VaultTracker App* a iPhone simulátor, spusti ⌘R.
Na fyzickom iPhone treba v Signing & Capabilities zvoliť vlastný tím.

**Testy:** ⌘U v Xcode, alebo:

```sh
xcodebuild test -workspace Project.xcworkspace -scheme "VaultTracker App" \
  -destination "platform=iOS Simulator,name=iPhone 17"
```

## Štruktúra

- `Darwin`: Xcode projekt, vstupný bod appky, ikona
- `Sources/VaultTracker`: obrazovky a dizajn systém (SwiftUI)
- `Sources/VaultTrackerCore`: modely, dáta, služby, ViewModely
- `Tests`: unit testy
- `api/vaults.json`: katalóg trezorov (REST zdroj)
- `assets`: zdrojové obrázky
