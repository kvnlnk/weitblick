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
| Windows | planned |
| Android, iOS | planned |

Each app works on its own. Pairing PC and phone will be optional.

The desktop app supports English and German. The first preview release (`0.1.0-rc.1`) is
German only and starts directly in the tray.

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

3. Start the AppImage. On a new installation, choose your language and whether Weitblick should
   start when you sign in. **Get started** saves your choices and starts the timer.
   **Try a break** saves the same choices and starts a real break right away. Closing the
   welcome window exits without saving.

Weitblick starts with your session by default. The autostart entry points to the file you started,
so keep the same path when you update. If you move the file, turn **Start with the system**
(„Mit dem System starten“) off and on again in Settings.

To check a download, put `SHA256SUMS` from the same release next to it, before renaming:

```sh
sha256sum --check --ignore-missing SHA256SUMS
```

### Requirements

- **GTK 3**, which desktop distributions normally include.
- **Tray integration** on GNOME needs the extension
  [AppIndicator and KStatusNotifierItem Support](https://extensions.gnome.org/extension/615/appindicator-support/).
  Ubuntu ships it turned on; on other distributions with GNOME, such as Fedora, install it first.
  Without a tray, Weitblick opens its window at startup. Launch it again to reopen the window.
- **FUSE 3** (`fusermount3`, package `fuse3`) to run the AppImage directly. Without it, start the file
  with `--appimage-extract-and-run`.
- **XWayland** in a Wayland session. Weitblick uses it because Wayland does not let an app place its
  own window in a corner.

### Full-screen apps on GNOME (optional)

**Delay reminders during full-screen apps** („Erinnerung bei Vollbild-Apps verschieben“) holds a
break back by 10 minutes at most while the focused window is in full screen. In an X11 session this
works right away. On Wayland, GNOME does not tell apps about other windows, so Weitblick needs a
small GNOME Shell extension (GNOME 45–50, tested on 50). It answers only yes or no, never
which app or window it is. Weitblick does not install it for you:

```sh
git clone --depth 1 https://github.com/kvnlnk/weitblick.git
gnome-extensions pack weitblick/packaging/gnome-extension/fullscreen@de.weitblick
gnome-extensions install fullscreen@de.weitblick.shell-extension.zip
```

Sign out and back in, then turn it on:

```sh
gnome-extensions enable fullscreen@de.weitblick
```

**Settings → About Weitblick → Technical details** then shows `gnome-extension` as the full-screen
detection. To remove it, run `gnome-extensions uninstall fullscreen@de.weitblick`.

### Remove

Choose **Quit** („Beenden“) in the tray menu, then delete the AppImage and these files:

```sh
rm -f ~/.config/autostart/weitblick.desktop
rm -rf ~/.local/share/de.weitblick.weitblick   # settings and statistics
```

## Use

- **Open the owl’s menu** to start a break, turn reminders off for an hour or until tomorrow, or
  open the settings. **Open Weitblick** shows the time until the next break and today's numbers.
- **Change the language** under **Settings → Appearance → Language** or
  **Einstellungen → Darstellung → Sprache**. Automatic follows the first supported language in
  your system preferences and falls back to English. The tray and windows switch immediately.
- **When the card appears**, look into the distance until it says “Well done”. You can skip the break
  or ask to be reminded in 5 minutes.
- **Being away counts.** After 5 minutes without input, or when you lock the screen, the interval
  starts over.
- **In the settings** you can change the interval and break length, and set quiet hours.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/showcase/windows-dark.png">
  <img src="assets/showcase/windows-light.png" alt="Left: the settings with interval, break length and quiet hours. Right: the window behind the owl with 7:36 minutes until the next break, 14 breaks today and 4:52 hours of screen time.">
</picture>

## Known limits

- Full-screen detection on Wayland is complete only on GNOME with the
  [extension](#full-screen-apps-on-gnome-optional). Elsewhere on Wayland, Weitblick recognizes
  only full-screen apps that run through XWayland.
- KDE Plasma and other desktops are not tested yet.

## Privacy

Everything stays on your computer, in `~/.local/share/de.weitblick.weitblick`. Weitblick has no
account, no server and no tracking.

## Development

Development notes are in `CLAUDE.md`, the plan in `TASKS.md`.

Requirements: Flutter 3.50.1 (see `.fvmrc`), melos (`dart pub global activate melos`), and for
Linux builds `clang cmake ninja-build pkg-config libgtk-3-dev`.

```sh
melos bootstrap
melos run analyze
melos run test
cd apps/desktop && flutter run -d linux
```

The pictures above come from the real widgets. After a change to the interface, render them again with
`dart run tool/gen_showcase.dart`.

## License

[MIT](LICENSE). Two parts keep their own license: the bundled fonts in
`packages/weitblick_ui/assets/fonts` (SIL Open Font License 1.1) and the review command in
`.claude/commands/pr-review.md` (Apache License 2.0, see `.claude/third-party`).
