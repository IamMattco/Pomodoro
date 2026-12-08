# Pomodoro – aplikacja w pasku menu macOS

- Po uruchomieniu w górnym pasku pojawia się licznik, np. `🍅 24:13`
- 25 min skupienia → 5 min przerwy (`☕️`) → skupienie… cyklicznie, z dźwiękiem przy zmianie
- Kliknięcie w licznik otwiera panel: pierścień postępu, Start/Pauza, Pomiń, Reset
- Statystyki: skupienie **dziś** i **w tym roku**
- Wykres słupkowy: domyślnie **Pn–Pt** bieżącego tygodnia, do wyboru **Miesiąc** i **Rok**
- Dane zapisywane lokalnie (UserDefaults)

## Wymagania
macOS 13 (Ventura) lub nowszy, Xcode albo Command Line Tools (`xcode-select --install`).

## Budowanie

```bash
cd Pomodoro
chmod +x build-app.sh
./build-app.sh
mv Pomodoro.app /Applications/
open /Applications/Pomodoro.app
```

Szybki test bez budowania .app: `swift run`

Uruchamianie przy starcie systemu: Ustawienia systemowe → Ogólne → Rzeczy otwierane podczas logowania → `+` → Pomodoro.

## Zmiana czasów
`Sources/Pomodoro/PomodoroTimer.swift` → `var duration` (25 * 60 i 5 * 60).
