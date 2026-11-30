# Vault Tracker VI

Neoficiálna fan companion appka na sledovanie a plánovanie bankových lúpeží (SwiftUI + [Skip](https://skip.dev) → iOS a Android).

> Unofficial fan project. Not affiliated with Rockstar Games.

## Požiadavky

- macOS, Xcode (overené na 27.2), iOS 17+
- JDK 21, Gradle, Android SDK (platforma 36), emulátor API 34
- Skip 1.9.19 alebo novší (overené na 1.9.23): `brew install skiptools/skip/skip`

Nastav `ANDROID_HOME`, napr. `export ANDROID_HOME=~/Library/Android/sdk`.
Ak `skip android emulator create` odmietne cmdline-tools 23 ako „too old“, vytvor emulátor v Android Studiu.

## Spustenie

**iOS:** otvor `Project.xcworkspace`, schéma *VaultTracker App*. Xcode build spúšťa aj Android verziu;
ak beží bez emulátora, nastav v `Darwin/VaultTracker.xcconfig` lokálne `SKIP_ACTION = none`.

**Android:**

```sh
gradle -p Android assembleDebug
adb install -r .build/Android/app/outputs/apk/debug/app-debug.apk
```

**Testy** (Swift aj Kotlin, prvý beh trvá približne 10 minút):

```sh
swift test --disable-keychain
```

## Štruktúra

- `Sources/VaultTracker`: obrazovky a dizajn systém (SwiftUI)
- `Sources/VaultTrackerCore`: modely, dáta, služby, ViewModely
- `Tests`: unit testy
- `api/vaults.json`: katalóg trezorov (REST zdroj)
- `assets`: zdrojové obrázky
