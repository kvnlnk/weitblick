# Weitblick

**20 Minuten Fokus. 20 Sekunden Horizont.**

Weitblick reminds you of the 20-20-20 rule: every 20 minutes of screen time, look at something
about 6 meters away for 20 seconds. It lives in the tray, shows a small card in the bottom right
corner and never takes the keyboard focus.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/showcase/break-dark.gif">
  <img src="assets/showcase/break-light.gif" alt="Someone types in an editor while the ring around the owl in the tray fills up. A small card appears in the bottom right corner, the owl looks into the distance and 20 seconds count down. Then the card says Gut gemacht (well done) and closes.">
</picture>

<sub>Sped up: in the app, a break comes every 20 minutes and lasts 20 seconds. The pictures show the
German interface.</sub>

| Platform | Status |
| --- | --- |
| Linux (x86_64, aarch64) | available as an AppImage, tested on Ubuntu with GNOME |
| Windows 10 (1809) and 11 (x64) | in development, not part of a release yet |
| Android, iOS | planned |

Each app works on its own. Pairing PC and phone will be optional. The desktop app speaks English
and German.

## Install on Linux

1. From the [releases page](https://github.com/kvnlnk/weitblick/releases), download the AppImage
   for your machine and `SHA256SUMS` from the same release. `uname -m` prints which one you need:
   `x86_64` for Intel and AMD, `aarch64` for ARM.
2. Check the download:

   ```sh
   cd ~/Downloads
   sha256sum --check --ignore-missing SHA256SUMS
   ```

   The line for your file must end in `OK`.
3. Put the AppImage where it can stay, under a name without the version, and make it executable:

   ```sh
   mkdir -p ~/Applications
   mv "Weitblick-0.1.0-$(uname -m).AppImage" ~/Applications/Weitblick.AppImage
   chmod +x ~/Applications/Weitblick.AppImage
   ```

4. Start it. On a new installation, choose your language and whether Weitblick should start when
   you sign in. **Get started** saves your choices and starts the timer. **Try a break** saves the
   same choices and starts a real break right away. Closing the welcome window exits without saving.

If the releases page does not list 0.1.0 yet, take the newest preview, `0.1.0-rc.2`, and use its
file name in step 3. It works the same way, but cannot detect full-screen apps.

### Requirements

- **glibc 2.38 or newer**, on x86_64 and aarch64 alike. `ldd --version` prints yours in the first
  line. Ubuntu 24.04, Debian 13 and Fedora 39 or later have it; Ubuntu 22.04 and Debian 12 are too
  old.
- **GTK 3**, which desktop distributions normally include.
- **Tray integration.** GNOME needs the extension
  [AppIndicator and KStatusNotifierItem Support](https://extensions.gnome.org/extension/615/appindicator-support/).
  Ubuntu ships it turned on; on other distributions with GNOME, such as Fedora, install it first.
- **FUSE 3** (`fusermount3`, package `fuse3`) to run the AppImage directly.
- **XWayland** in a Wayland session. Weitblick uses it because Wayland does not let an app place its
  own window in a corner.

### Desktops and sessions

| Session | Status | Full-screen detection |
| --- | --- | --- |
| GNOME on Wayland | tested on Ubuntu 26.04 with GNOME 50 | with the [extension](#full-screen-apps-on-gnome-optional) |
| X11 | should work, not tested on a real desktop | built in |
| KDE Plasma and others on Wayland | not tested | only apps that run through XWayland |

### Full-screen apps on GNOME (optional)

**Delay reminders during full-screen apps** („Erinnerung bei Vollbild-Apps verschieben“) holds a
break back by 10 minutes at most while the focused window is in full screen and you keep using the
mouse or keyboard. If you only watch, [being away](#use) comes first: after 5 minutes without input
the interval starts over, also in full screen.

On Wayland, GNOME does not tell apps about other windows, so Weitblick needs a small GNOME Shell
extension (GNOME 45–50, tested on 50). It answers only yes or no, never which app or window it is.
In an X11 session you do not need it. It needs Weitblick 0.1.0 or later; the previews do not use it.

1. Download `fullscreen@de.weitblick.shell-extension.zip` from the same release as the AppImage. The
   `sha256sum` command above checks it too.
2. Install it:

   ```sh
   gnome-extensions install --force ~/Downloads/fullscreen@de.weitblick.shell-extension.zip
   ```

3. Sign out and back in. GNOME finds a new extension only then.
4. Turn it on:

   ```sh
   gnome-extensions enable fullscreen@de.weitblick
   ```

**Settings → About Weitblick → Technical details** then shows `gnome-extension` as the full-screen
detection. If the settings were already open, close and reopen them.

## Update

Weitblick does not look for updates, because it never goes online. To update:

1. Download the new AppImage and check it as described above.
2. Choose **Quit** („Beenden“) in the tray menu.
3. Replace the file under the same name, for example `~/Applications/Weitblick.AppImage`, make it
   executable and start it. Your settings and statistics stay.

**Starting at sign-in** always uses the path from when you turned it on. An update does not change
it. If the new file has another name or folder, or if the path contains spaces and the entry comes
from a preview, start the new file, then turn **Start with the system** („Mit dem System starten“)
off and on again in the settings.

To update the GNOME extension, repeat its steps 1 to 3. It stays turned on.

**Coming from a preview (`0.1.0-rc.1` or `0.1.0-rc.2`)?** Update the same way; you normally
skip the welcome window. It appears once if the preview has not saved any settings or statistics yet.
Keep the old AppImage until you are happy with the new one. To go back to `0.1.0-rc.2`, quit
Weitblick and put the old file in place again; both versions use the same settings and statistics.

## Remove

Choose **Quit** („Beenden“) in the tray menu, then:

```sh
rm -f ~/Applications/Weitblick.AppImage
rm -f ~/.config/autostart/weitblick.desktop
rm -rf ~/.local/share/de.weitblick.weitblick   # settings and statistics
```

If you installed the GNOME extension:

```sh
gnome-extensions uninstall fullscreen@de.weitblick
```

## Install on Windows

Windows is not part of a release yet; 0.1.0 is for Linux only. The steps below apply from the first
release that lists Windows files.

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

- **Open the owl’s menu** (on Windows with the right mouse button) to start a break, turn reminders off for an hour or until tomorrow, or
  open the settings. **Open Weitblick**, on
  Windows also a left click, shows the time until the next break and today's numbers.
- **Change the language** under **Settings → Appearance → Language** or
  **Einstellungen → Darstellung → Sprache**. Automatic follows the first supported language in
  your system preferences and falls back to English. The tray and windows switch immediately.
- **When the card appears**, look into the distance until it says “Well done”. You can skip the break
  or ask to be reminded in 5 minutes.
- **Being away counts.** After 5 minutes without mouse or keyboard input, or when you lock the
  screen, the interval starts over. Watching a video without touching anything counts as being away
  too, even in full screen.
- **Until tomorrow** means until the next 4:00 in the morning, also if you restart Weitblick or the
  computer before then.
- **In the settings** you can change the interval and break length, and set quiet hours.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/showcase/windows-dark.png">
  <img src="assets/showcase/windows-light.png" alt="Left: the settings with interval, break length and quiet hours. Right: the window behind the owl with 7:36 minutes until the next break, 14 breaks today and 4:52 hours of screen time.">
</picture>

## Troubleshooting

**The AppImage does not start.** Run it in a terminal to see the message. If it says
`GLIBC_2.38' not found`, your distribution is too old, see [Requirements](#requirements). If it
mentions FUSE, install the package `fuse3`, or start the file with `--appimage-extract-and-run`. The
entry for starting at sign-in does not include that option, so it needs FUSE.

**There is no owl in the tray.** On GNOME, check that the AppIndicator extension is installed and
turned on, then sign out and back in. Without a tray, Weitblick opens its window at startup;
start it again to reopen the window.

**Weitblick does not start when you sign in.** Look at the path after `Exec=` in
`~/.config/autostart/weitblick.desktop`. It must lead to your AppImage, and a path with spaces must
be in quotes. If you moved or renamed the file, or the quotes are missing, start the file from where
it is now and turn **Start with the system** off and on again in the settings. Avoid the characters
`"`, `'`, `$`, `%`, `\` and the backtick in the path: not every desktop can start such an entry.

**A break appears on top of a full-screen app.** After 10 minutes that is intended. If it happens
right away, check that **Delay reminders during full-screen apps** is on, then look at **Settings →
About Weitblick → Technical details**:

| Full-screen detection | Meaning |
| --- | --- |
| `gnome-extension` | The GNOME extension answers. |
| `x11` | X11 session, detection is built in. |
| `xwayland` | A full-screen XWayland app was in focus at the last check. |
| `not available` | Wayland without the extension. Weitblick recognizes only XWayland apps. |

On GNOME, `gnome-extensions info fullscreen@de.weitblick` should say `State: ACTIVE`. If the
extension is unknown, sign out and back in. Only the focused window counts, so a video in full screen
on a second monitor does not delay a break while you work in another window.

If something else goes wrong, please
[open an issue](https://github.com/kvnlnk/weitblick/issues) with your distribution, desktop, session
type (`echo $XDG_SESSION_TYPE`) and the technical details from the settings.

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
