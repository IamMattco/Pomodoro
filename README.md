![Pomodoro](https://iammattmroz.pl/uploads/projects/img_6b17f079c55dd2.34057476_5afbba1b861786e5.png)

# Pomodoro

A small Pomodoro timer that lives in the macOS menu bar. SwiftUI, no dependencies.

- The menu bar shows a countdown, e.g. `🍅 24:13`
- 25 min focus → 5 min break (`☕️`) → focus…, and a long break (`🌴`) after every 4 sessions
- Sound and a notification banner at each switch
- Click the timer to open a panel: progress ring, Start/Pause, Skip, Reset
- Window button in the panel opens a bigger window: the timer on the left, stats and a taller chart on the right. While it is open, Pomodoro shows in the Dock and in ⌘Tab
- Gear menu: focus, break and long break length, how often the long break comes, notifications
- Stats: focus time **today**, sessions today and hours **this year**
- Bar chart: the current **week** (Saturday and Sunday show up when you worked on them), or **Month** / **Year**
- Optional sync through iCloud Drive: several Macs add up to one set of stats (see below)
- English and Polish, following the system language
- Stats are a JSON file on your Mac (or in your iCloud Drive), the app itself makes no network calls

## Requirements

macOS 13 (Ventura) or later, with Xcode or the Command Line Tools (`xcode-select --install`).

## Download

Grab `Pomodoro.zip` from the [latest release](https://github.com/IamMattco/Pomodoro/releases/latest), unzip, move `Pomodoro.app` to Applications. It works on Apple Silicon and Intel.

The app is not notarized by Apple (that needs a paid developer account), so the first launch is blocked. Either right-click the app → **Open** → **Open**, or go to System Settings → Privacy & Security → **Open Anyway**. In Terminal the same thing is:

```bash
xattr -dr com.apple.quarantine /Applications/Pomodoro.app
```

## Build

```bash
git clone https://github.com/IamMattco/Pomodoro.git
cd Pomodoro
./build-app.sh
mv Pomodoro.app /Applications/
open /Applications/Pomodoro.app
```

Quick run without building the .app: `swift run`

To start it at login: System Settings → General → Login Items → `+` → Pomodoro.

## Stats on several Macs (iCloud Drive)

Gear icon at the bottom of the panel → **Sync via iCloud Drive**, on each Mac. The stats move to `iCloud Drive/Pomodoro/stats.json` and the panel shows how many Macs are counted.

Every Mac keeps its own counters in that file and only ever writes its own, so two Macs running a timer at the same time never overwrite each other and nothing is counted twice: the tiles and charts show the sum. Stats from version 1.0 (kept in UserDefaults) become this Mac's counters on the first launch.

## Releases

Push a tag and GitHub Actions builds a universal `Pomodoro.app` and attaches it to a release:

```bash
git tag v1.1.0 && git push origin v1.1.0
```

Locally: `VERSION=1.1.0 UNIVERSAL=1 ./build-app.sh`.

## Customizing

- Duration choices: `Sources/Pomodoro/Settings.swift` → `AppSettings`
- Texts and languages: `Sources/Pomodoro/L10n.swift`

To try the other language without changing system settings:

```bash
swift run Pomodoro -AppleLanguages '(en)'
```

## License

[MIT](LICENSE)
