<p align="center"><img src="Support/AppIcon.png" width="128" alt="Chai icon"></p>

# Chai

A tiny, free, open-source macOS menu bar app that keeps your Mac awake.

Click the cup for a native macOS menu: turn it on, pick a duration, done.
Everything else — schedule, battery rules, Teams — is in **Settings… (⌘,)**.

## Features

- **One-click toggle** from the menu bar (filled cup = awake)
- **Timers**: 15 min, 30 min, 1, 2, 4 or 8 hours, or always
- **Let the display sleep**: the screen turns off but the Mac keeps running —
  good for downloads, builds and backups
- **Schedule**: keep awake on chosen days between set times (e.g. Mon–Fri
  09:00–18:00). Overnight windows like 22:00–02:00 work too. Turning Chai off
  by hand during the window is respected.
- **Battery safety**: pause while on battery, and/or switch off completely
  below a chosen charge level
- **Start at login** and **turn on at launch**
- **Keep apps active** (optional, off by default): after 90 seconds idle,
  simulates a little input so Teams — on the Mac or inside a Windows 365 Cloud
  PC / Remote Desktop session — stays *Available*. It sends Caffeine's in-place
  mouse event (the pointer doesn't move) plus a Shift tap, optionally only
  while Windows App is in front.
  Needs Accessibility permission. Check your employer's policy before using it
  on a managed machine.
- No Dock icon, no accounts, no analytics, no network access

## How it works

Keeping the Mac awake: Chai uses the same macOS power-management assertions as Apple's built-in
`caffeinate` command. Like Caffeine, each assertion expires after a few seconds
and is renewed every 10 seconds, so it can never get stuck on. It doesn't move your
mouse, change system settings, or need admin rights. If Chai quits or crashes,
macOS releases the assertion automatically and your Mac sleeps normally again.

> **Lid closed:** like Caffeine, Chai does not keep a MacBook awake with the lid
> closed (unless an external display, keyboard and power are connected —
> standard macOS clamshell mode).

## Install

1. Download `Chai.zip` from the [latest release](../../releases/latest).
2. Unzip and drag **Chai.app** into **Applications**.
3. The app isn't notarized yet, so the first time:
   - open it, dismiss the warning, then go to **System Settings → Privacy &
     Security** and click **Open Anyway**, or
   - run `xattr -dr com.apple.quarantine /Applications/Chai.app`

Requires macOS 13 Ventura or later. Works on Apple Silicon and Intel.

## Build from source

You need Xcode or the Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/YOUR-USERNAME/chai.git
cd chai
./scripts/build-app.sh
open build/Chai.app
```

For a quick run during development: `swift run` (a Dock icon will show,
because it isn't running as a bundled app).

Or open the folder in Xcode (`xed .`) and press ⌘R.

## Releasing

Push a version tag and GitHub Actions builds a universal `Chai.zip` and
attaches it to a GitHub Release:

```bash
git tag v0.1.0
git push origin v0.1.0
```

## Project layout

```
Sources/Chai/
  ChaiApp.swift          App entry: menu bar item + Settings window
  MenuContent.swift      The native menu shown when you click the cup
  PanelView.swift        Settings window: status, timers, options
  SettingsView.swift     General, Teams, schedule and battery cards
  DurationPreset.swift   The 15 min … 8 h / until-off choices
  Style.swift            Shared colours, cards, switches
  SessionManager.swift   State and rules (timer, schedule, battery)
  SleepController.swift  IOKit power assertion wrapper
  ActivityNudger.swift   Keep apps active: idle detection + mouse/key input
  PowerSource.swift      Battery / AC detection
  Schedule.swift         Work-hours window logic
Support/Info.plist       Bundle settings (LSUIElement = menu bar only)
Support/AppIcon.*        App icon (edit the .svg; .icns/.png are generated)
scripts/build-app.sh     Builds Chai.app and Chai.zip
```

## Contributing

Issues and pull requests are welcome. Ideas on the list:

- [ ] Keep awake while a chosen app is running (Zoom, Teams, Xcode)
- [ ] Choose the nudge key and interval
- [ ] Global keyboard shortcut
- [ ] Notification when a timer ends
- [ ] Usage stats
- [ ] Notarized releases

## Credits

Chai's keep-awake and "keep apps active" logic is based on
[Caffeine](https://github.com/domzilla/Caffeine) by Tomas Franzén, Michael Jones
and Dominic Rodemer (MIT License). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## License

[MIT](LICENSE)
