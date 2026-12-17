# Weitblick

**20 Minuten Fokus. 20 Sekunden Horizont.**

Weitblick reminds you of the 20-20-20 rule: every 20 minutes of screen time, look at something
about 6 meters away for 20 seconds. It lives in the tray, shows a small card in the bottom right
corner and never takes the keyboard focus.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/showcase/break-dark.gif">
  <img src="assets/showcase/break-light.gif" alt="Someone types in an editor while the ring around the owl in the tray fills up. A small card appears in the bottom right corner, the owl looks into the distance and 20 seconds count down. Then the card says Gut gemacht (well done) and closes.">
</picture>

<sub>Sped up: in the app, a break comes every 20 minutes and lasts 20 seconds.</sub>

| Platform | Status |
| --- | --- |
| Linux (x86_64, aarch64) | available as an AppImage, tested on Ubuntu with GNOME |
| Windows 10 (1809) and 11 (x64) | available as an installer or ZIP, tested on Windows 11 |
| Android, iOS | planned |

Each app works on its own; pairing PC and phone will be optional. The app is in German for now.

## Install on Linux

1. Download the AppImage for your machine from the
   [releases](https://github.com/kvnlnk/weitblick/releases): `x86_64` for Intel and AMD, `aarch64`
   for ARM. `uname -m` prints which one you have.
2. Put it where it can stay, under a name without the version, and make it executable:

   ```sh
   mkdir -p ~/Applications
   mv ~/Downloads/Weitblick-*.AppImage ~/Applications/Weitblick.AppImage
   chmod +x ~/Applications/Weitblick.AppImage
   ```

3. Start it. The owl appears in the tray.

Weitblick starts with your session by default. The autostart entry points to the file you started,
so keep the same path when you update. If you move the file, turn "Mit dem System starten" in the
settings off and on again.

To check a download, put `SHA256SUMS` from the same release next to it, before renaming:

```sh
sha256sum --check --ignore-missing SHA256SUMS
```

### Requirements

- **GTK 3**, which desktop distributions normally include.
- **A tray.** On GNOME this needs the extension
  [AppIndicator and KStatusNotifierItem Support](https://extensions.gnome.org/extension/615/appindicator-support/).
  Ubuntu ships it turned on; on other distributions with GNOME, such as Fedora, install it first.
  Without it there is no icon; starting Weitblick a second time still opens its window.
- **FUSE 3** (`fusermount3`, package `fuse3`) to run the AppImage directly. Without it, start the file
  with `--appimage-extract-and-run`.
- **XWayland** in a Wayland session. Weitblick uses it because Wayland does not let an app place its
  own window in a corner.

### Remove

Choose "Beenden" in the tray menu, then delete the AppImage and these files:

```sh
rm -f ~/.config/autostart/weitblick.desktop
rm -rf ~/.local/share/de.weitblick.weitblick   # settings and statistics
```

## Install on Windows

1. Download `Weitblick-<version>-windows-x64-setup.exe` from the
   [releases](https://github.com/kvnlnk/weitblick/releases) and run it. It installs for your user only
   and needs no administrator rights.
2. The files are not signed, so SmartScreen may warn you. "Weitere Informationen", then "Trotzdem
   ausführen" starts the installer.
3. The owl appears in the tray. Windows puts new icons behind the arrow next to the clock; drag the
   owl onto the taskbar to keep it in sight.

Without installing: unpack the ZIP from the same release to a place where it can stay and start
`weitblick.exe`.

To update, run the new installer; it ends the running app first. To remove Weitblick, use the Windows
settings ("Installierte Apps"). Your settings and statistics stay in `%APPDATA%\Weitblick` until you
delete that folder. If you used the ZIP, turn "Mit dem System starten" off before you delete it.

## Use

- **Click the owl** for the menu (on Windows with the right button): start a break now ("Pause jetzt"),
  turn reminders off for an hour or until tomorrow, or open the settings. "Weitblick öffnen", on
  Windows also a left click, shows the time until the next break and today's numbers.
- **When the card appears**, look into the distance until it says "Gut gemacht". You can skip the break
  or ask to be reminded in 5 minutes.
- **Being away counts.** After 5 minutes without input, or when you lock the screen, the interval
  starts over.
- **In the settings** you can change the interval and break length, and set quiet hours.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/showcase/windows-dark.png">
  <img src="assets/showcase/windows-light.png" alt="Left: the settings with interval, break length and quiet hours. Right: the window behind the owl with 7:36 minutes until the next break, 14 breaks today and 4:52 hours of screen time.">
</picture>

## Known limits

- "Erinnerung bei Vollbild-Apps verschieben" has no effect on Linux yet.
- KDE Plasma and other desktops are not tested yet.

## Privacy

Everything stays on your computer, in `~/.local/share/de.weitblick.weitblick` (Linux) or
`%APPDATA%\Weitblick` (Windows). Weitblick has no account, no server and no tracking.

## Development

Development notes are in `CLAUDE.md`, the plan in `TASKS.md`.

Requirements: Flutter 3.50.1 (see `.fvmrc`), melos (`dart pub global activate melos`), and for
Linux builds `clang cmake ninja-build pkg-config libgtk-3-dev`, for Windows builds Visual Studio 2022
with "Desktop development with C++".

```sh
melos bootstrap
melos run analyze
melos run test
cd apps/desktop && flutter run -d linux   # or -d windows
```

The golden tests compare with Linux renderings and fail on other systems.

To build the Windows installer and ZIP, in PowerShell:

```powershell
cd apps/desktop; flutter build windows --release; cd ../..
packaging/windows/build_installer.ps1 -Bundle apps/desktop/build/windows/x64/runner/Release -Version 0.1.0 -OutputDir build/windows
```

The pictures above come from the real widgets. After a change to the interface, render them again with
`dart run tool/gen_showcase.dart`.

## License

[MIT](LICENSE). Two parts keep their own license: the bundled fonts in
`packages/weitblick_ui/assets/fonts` (SIL Open Font License 1.1) and the review command in
`.claude/commands/pr-review.md` (Apache License 2.0, see `.claude/third-party`).
