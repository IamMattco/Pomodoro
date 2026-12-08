![Pomodoro](https://iammattmroz.pl/uploads/projects/img_6b17f079c55dd2.34057476_5afbba1b861786e5.png)

# Pomodoro

A small Pomodoro timer that lives in the macOS menu bar. SwiftUI, no dependencies.

- The menu bar shows a countdown, e.g. `🍅 24:13`
- 25 min focus → 5 min break (`☕️`) → focus…, with a sound at each switch
- Click the timer to open a panel: progress ring, Start/Pause, Skip, Reset
- Stats: focus time **today**, sessions today and hours **this year**
- Bar chart: **Mon–Fri** of the current week, or **Month** / **Year**
- English and Polish, following the system language
- Data stays on your Mac (UserDefaults), no network access

## Requirements

macOS 13 (Ventura) or later, with Xcode or the Command Line Tools (`xcode-select --install`).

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

## Customizing

- Durations: `Sources/Pomodoro/PomodoroTimer.swift` → `Phase.duration`
- Texts and languages: `Sources/Pomodoro/L10n.swift`

To try the other language without changing system settings:

```bash
swift run Pomodoro -AppleLanguages '(en)'
```

## License

[MIT](LICENSE)
