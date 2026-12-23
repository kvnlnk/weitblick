# Weitblick: Umsetzungsplan

Ein Branch und ein PR pro Task. Tasks ohne gegenseitige Abhängigkeit (siehe "Abhängig von") dürfen parallel in eigenen Worktrees laufen (Ablauf in `CLAUDE.md`), z. B. T02 und T03. Kevin prüft jeden PR vor dem Merge. Konventionen stehen in `CLAUDE.md`, das Design in `design/`. (Ursprünglich war ein paralleler Multi-Agent-Ablauf geplant; am 01.12.2026 auf sequenziell umgestellt, Linux zuerst; ebenfalls am 01.12.2026 wieder für unabhängige Tasks geöffnet.)

**Produktentscheidungen, die für alle Tasks gelten**

- Desktop-App (Windows, Linux) und Handy-App (Android, iOS) funktionieren **jeweils komplett eigenständig**. Niemand muss koppeln.
- Die Kopplung PC und Handy ist **optional** und kommt in Phase 2 (T09), nach dem MVP.
- Die Pause auf dem Desktop ist eine **kleine Karte unten rechts**, kein Vollbild, und nimmt nie den Fokus.
- Die Eule spielt bei jeder Pause eine zufällige Animation (nie zweimal dieselbe hintereinander, "Kopf drehen" selten).
- Keine Server, kein Tracking. Alle Daten lokal.

---

## 1. Reihenfolge

**Phase A: Desktop unter Linux (Ubuntu)**, damit Kevin jeden Schritt direkt nutzen kann.

| Schritt | Task | Hinweis |
| --- | --- | --- |
| A1 | T00 Repo, Verträge, CI | nur Linux-Teile (Desktop-App mit `--platforms=linux`), keine Issues/Milestones |
| A2 | T01 Timer-Engine | |
| A3 | T06 Einstellungen und Statistik speichern | |
| A4 | T04 Desktop-Leerlauf | **nur Linux** (GNOME, KDE, X11, logind); Windows in Phase B |
| A5 | T02 UI-Grundlagen | |
| A6 | T03 Eule | |
| A7 | T07 Desktop-App | **nur Linux**: Screenshots nur Linux, Fokus-Check nur GNOME und KDE; Windows-Screenshots und -Fokus-Check in Phase B. Wayland siehe Hinweis unten |
| A8 | T10 Release | nur Linux: Workflow baut AppImage (optional `.deb`) bei Tag `v*`; Abnahme: Test-Tag erzeugt ein Release mit AppImage, AppImage startet auf Ubuntu 24.04. Windows/Android-Artefakte in Phase B/C |

**Stand Phase A (23.12.2026):** A1 bis A8 sind gemergt, dazu kamen Englisch, das Willkommensfenster (D5) und die Vollbild-Erkennung. Auf die Vorabversionen `v0.1.0-rc.1` bis `v0.1.0-rc.3` folgt das erste stabile Release `v0.1.0` (AppImages, GNOME-Erweiterung als ZIP, `SHA256SUMS`; Einleitung der Release Notes in `docs/releases/v0.1.0.md`). Ein `.deb` gibt es nicht. Beide AppImages brauchen glibc ab 2.38. Offene Prüfungen stehen in Abschnitt 4. Die Haken in den Tasks bleiben unverändert, weil sie auch spätere Plattformen betreffen.

**Phase B: Windows** (Code gemergt mit PR #20, noch kein Release; Willkommensfenster und Zusammenführung mit dem Linux-Stand nur in CI gebaut, nicht auf echtem Windows geprüft). T04-Windows-Backend, T07 für Windows (`flutter create --platforms=windows`), T10 Installer.

**Phase C: Android.** T05-Android, T08 für Android, T10 APK/AAB.

**Phase D: iOS.** T05-iOS-Scheduler, T08 für iOS.

**Phase E: Kopplung (T09).** Erst wenn Kevin es sagt.

**Wayland-Hinweis (A7):** Unter Wayland darf eine App ihr Fenster weder selbst positionieren noch "immer oben" halten. Plan: Desktop-App unter XWayland starten (`GDK_BACKEND=x11` im Starter bzw. `.desktop`-Eintrag), damit Karte unten rechts und Popover am Tray funktionieren. Rückfall: normale Systembenachrichtigung. Im PR dokumentieren, was unter GNOME/KDE Wayland tatsächlich geht. **Umgesetzt:** Der Runner setzt `GDK_BACKEND=x11` selbst; unter GNOME Wayland geprüft (#9), KDE offen. Den Rückfall auf eine Systembenachrichtigung gibt es noch nicht.

---

## 2. Verträge

Alle Pakete reden nur hierüber miteinander. Quelle der Wahrheit ist der Code in `packages/weitblick_core/lib/src/contracts/` (mit Dartdoc), die Fakes liegen in `packages/weitblick_core/lib/testing.dart`. Kurzüberblick:

- `Clock` (`now()`) und `Ticker` (`periodic(period, onTick)` → `TickerSubscription.cancel()`). Logik nutzt nie `DateTime.now()` oder `Timer` direkt. `FakeClock` implementiert beides; `advance(d)` feuert alle fälligen Takte in Reihenfolge.
- `ActivityState`, `ActivitySample`, `ActivitySource`
- `EnginePhase`, `EngineState` (mit `copyWith`, `untilBreak`, `progress`), `BreakOutcome`, `BreakRecord`, `BreakEngine`, `OwlAnimationPicker`
- `DayStats`, `StatsRepository`
- `DayTime`, `TimeWindow` (Wochentage, über Mitternacht), `ThemePreference`, `WeitblickSettings` (Standardwerte, Bereiche, `clamped()`, `isQuiet()`), `SettingsRepository`
- `BreakAction`, `BreakPresenter`
- `SyncEventType`, `SyncEvent`, `SyncTransport` (Phase 2, nur Interface). `pairing` in den Einstellungen kommt mit T09 als eigener Vertrags-PR.

Fakes: `FakeClock`, `FakeActivitySource`, `InMemoryStatsRepository`, `InMemorySettingsRepository`, `FakeBreakPresenter`, `FakeOwlAnimationPicker`.

---

## 3. Tasks

### T00 Repo, Verträge, CI

- **Branch:** `feat/t00-setup`
- **Besitzt:** alles auf oberster Ebene, `.github/`, Paket-Gerüste, `packages/weitblick_core/lib/src/contracts/`, `packages/weitblick_core/lib/testing.dart`
- **Umfang:**
  - GitHub-Repo `kvnlnk/weitblick` (anfangs privat, inzwischen öffentlich, MIT-Lizenz). Claude-PR-Review-Workflows wie im website-Repo.
  - Monorepo mit melos und Dart Pub Workspaces, Struktur wie in `CLAUDE.md`. Flutter-Version pinnen (aktuelle stabile, in `.fvmrc` und in der CI).
  - Leere Pakete und Apps anlegen: in Phase A nur `weitblick_core`, `weitblick_ui`, `weitblick_desktop_platform` und `apps/desktop` (`--platforms=linux`, Org `de.weitblick`). Windows, Handy und Sync kommen in ihrer Phase dazu.
  - Strenge Lints (`very_good_analysis` oder `flutter_lints` plus strenge Regeln), Format 100 Zeichen.
  - Verträge aus Abschnitt 2 inklusive Dartdoc. Fakes: `FakeClock` (manuell vorspulbar, zugleich `Ticker`), `FakeActivitySource`, `InMemoryStatsRepository`, `InMemorySettingsRepository`, `FakeBreakPresenter`, `FakeOwlAnimationPicker`.
  - melos-Skripte: `analyze`, `test`, `format`, `format:check` (`gen` kommt mit T02).
  - `.github/workflows/ci.yml`: bei PR und Push auf main: format-check, analyze, test, `flutter build linux` als Smoke-Test.
  - `.github/pull_request_template.md` (Was, Wie getestet, Abnahmekriterien, Screenshots, Folgearbeit).
  - `design/` unverändert übernehmen.
- **Abnahme:**
  - [ ] `melos bootstrap && melos run analyze && melos run test` grün
  - [ ] CI läuft auf dem PR grün
  - [ ] Verträge kompilieren, Fakes haben eigene Tests

### T01 Timer-Engine

- **Branch:** `feat/t01-core-engine`
- **Besitzt:** `packages/weitblick_core/lib/src/engine/`, `packages/weitblick_core/test/engine/`
- **Abhängig von:** T00
- **Ziel:** `DefaultBreakEngine implements BreakEngine`, reine Logik, gleiche Engine auf Desktop und Handy.
- **Regeln:**
  - Bildschirmzeit zählt, solange `state == active` und `idleFor < restThreshold`. Lesen ohne Eingabe zählt also mit.
  - `idleFor >= restThreshold` oder `locked`: Intervall auf 0, Phase `resting`, Record mit `rested` nur wenn mindestens 1 Minute Arbeit im Intervall war.
  - `worked >= interval`: Phase `inBreak`, Animation über `OwlAnimationPicker`, `BreakPresenter.showBreak`, Countdown läuft sofort. Restzeit jede Sekunde an `updateRemaining`.
  - Countdown abgelaufen: `done`, `showDone`, nach 4 s `hide`, Intervall auf 0.
  - `skip`: `skipped`, `hide`, Intervall auf 0. `snooze`: `snoozed`, `worked = interval - 5 min`, `snoozesInRow + 1`.
  - Während `inBreak` geht der Nutzer in den Leerlauf oder sperrt: zählt als `done` (er ist ja weg vom Schirm).
  - `fullscreenAppActive` und Einstellung aktiv: Pause höchstens 10 Minuten verschieben, dann trotzdem zeigen. Leerlauf geht vor: 5 Minuten ohne Eingabe setzen das Intervall auch im Vollbild zurück.
  - Ruhezeiten: Phase `quietHours`, nichts zählt. `pauseFor` / `pauseUntilTomorrow` (bis 04:00 nächster Tag) / `resume`.
  - Bildschirmzeit (aktiv gezählt) geht minütlich gebündelt an `StatsRepository.addActiveTime`, Records an `addBreak`.
  - Einstellungsänderungen wirken sofort (neues Intervall gilt für das laufende Intervall).
- **Nicht im Umfang:** UI, Plattformcode, Speicherung.
- **Abnahme:**
  - [ ] Alle Regeln oben einzeln mit `FakeClock` und `FakeActivitySource` getestet
  - [ ] Ein simulierter 8-Stunden-Tag mit gemischten Leerlaufphasen liefert erwartete Anzahl Pausen
  - [ ] Keine echten Timer in Tests, Laufzeit der Engine-Tests unter 5 s
  - [ ] Zeilenabdeckung des Ordners mindestens 90 %

### T02 UI-Grundlagen: Tokens, Theme, Widgets

- **Branch:** `feat/t02-ui-foundation`
- **Besitzt:** `packages/weitblick_ui/` (außer `lib/src/owl/`), `tool/gen_tokens.dart`
- **Abhängig von:** T00
- **Umfang:**
  - `tool/gen_tokens.dart` liest `design/tokens.json` und erzeugt `packages/weitblick_ui/lib/src/tokens.g.dart`: Farben hell und dunkel als `ThemeExtension<WeitblickColors>`, Abstände, Radien, Textstile. Aliase wie `{pine}` auflösen. `melos run gen` ruft es auf.
  - Schriften Bricolage Grotesque, Atkinson Hyperlegible Next, Atkinson Hyperlegible Mono als Assets im Paket bündeln, OFL-Lizenzen dazulegen.
  - `weitblickTheme(Brightness)` mit Material 3, Farben und Schriften aus den Tokens.
  - Widgets: `ProgressRing` (Größe, Strichstärke, Wert 0..1, Farbe, Track, Kind in der Mitte), `BreakProgressBar`, `StatTile`, `WeitblickChip`, `DeviceCard` (Zustand nicht gekoppelt/gekoppelt laut `design/screens.md` M1), `WeekBars` (7 Balken, heute hervorgehoben), Buttons über das Theme (primär `pine`, sekundär mit Rand `line`, Text-Button `ink-muted`), alle mindestens 44 px hoch.
  - Beispiel-App `packages/weitblick_ui/example/` zeigt alle Widgets hell und dunkel.
- **Abnahme:**
  - [ ] Keine Hex-Werte außerhalb von `tokens.g.dart`
  - [ ] Golden-Tests für jedes Widget hell und dunkel
  - [ ] Generator idempotent (zweimal laufen lassen ergibt keinen Diff), Test dafür
  - [ ] Kontrast der Textpaare aus dem Brand Book per Test geprüft (mindestens 4.5:1)

### T03 Eule: Animationen, Auswahl, Icons

- **Branch:** `feat/t03-owl`
- **Besitzt:** `packages/weitblick_core/lib/src/owl/`, `packages/weitblick_ui/lib/src/owl/`, `packages/weitblick_ui/assets/owl/`, `tool/gen_icons.dart`, `assets/icons/` (oberste Ebene)
- **Abhängig von:** T00
- **Kontext:** `design/mascot/README.md`, `weitblick-owl-animations.json`, `weitblick-owl-sprites.png` (17 Frames à 20x20 px, nebeneinander)
- **Umfang:**
  - Core: Modell und Parser für die Animations-JSON. `WeightedOwlPicker implements OwlAnimationPicker` mit injizierbarem `Random`, Gewichte aus der JSON, nie zweimal hintereinander dieselbe, nie "celebrate".
  - UI: `OwlSprite`-Widget: spielt eine Animation per Name (Schleife oder einmal, Callback am Ende) oder zeigt einen statischen Zustand (`focus`, `far`, `blink`, `center`, `left`, `up`). Zeichnet aus dem Sprite Sheet mit `FilterQuality.none`, Größe wird auf ganzzahlige Vielfache von 20 abgerundet. Bei `MediaQuery.disableAnimations`: statisches Frame "far".
  - `tool/gen_icons.dart`: erzeugt aus dem Sprite Sheet Tray-Icons (16, 24, 32 px; Zustände Fokus mit Ring-Fortschritt in 8 Stufen, Pause, Pausiert) als PNG und `.ico`, dazu App-Icons für alle Plattformen aus `design/mascot/static/weitblick-app-icon-1024.png` (z. B. über `flutter_launcher_icons`-Konfiguration für T07/T08 vorbereitet).
- **Abnahme:**
  - [ ] Picker-Tests: 10.000 Ziehungen, nie Wiederholung, "headTurn" zwischen 1 % und 3 %, "celebrate" nie
  - [ ] Golden-Tests: jedes statische Frame, erstes und letztes Frame jeder Animation
  - [ ] Test, dass die Gesamtdauer jeder Animation der JSON entspricht
  - [ ] Icons liegen erzeugt im Repo, Generator idempotent

### T04 Desktop-Leerlauf (Windows, Linux)

- **Branch:** `feat/t04-desktop-idle`
- **Besitzt:** `packages/weitblick_desktop_platform/`
- **Abhängig von:** T00
- **Ziel:** `DesktopActivitySource implements ActivitySource`.
- **Umfang:**
  - Windows über `dart:ffi` und Paket `win32`: Leerlauf mit `GetLastInputInfo`, gesperrt wenn `OpenInputDesktop` fehlschlägt, Vollbild über `SHQueryUserNotificationState` (Busy, D3D-Vollbild, Präsentationsmodus).
  - Linux, in dieser Reihenfolge versuchen und das erste Funktionierende nehmen: GNOME `org.gnome.Mutter.IdleMonitor` (`GetIdletime`), `org.freedesktop.ScreenSaver.GetSessionIdleTime` (KDE), X11 `XScreenSaverQueryInfo` über `libXss.so.1`. Sperre über logind (`LockedHint` der Session) per D-Bus. Kein Backend gefunden: immer `active`, aber Sperre weiter auswerten, und `diagnostics` meldet das.
  - Linux-Vollbild (ergänzt mit #23): zuerst die optionale GNOME-Erweiterung `fullscreen@de.weitblick` (`packaging/gnome-extension/`, antwortet nur ja oder nein), dann X11/XWayland über XCB. Ohne Antwort gilt nichts als Vollbild.
  - Abfrage alle 5 s, Änderungen sofort senden. Kein Polling, wenn `stop()`.
  - `diagnostics()` liefert, welches Backend aktiv ist (für die Einstellungen "Über").
- **Abnahme:**
  - [ ] Backend-Auswahl und Umrechnung per Unit-Tests mit gefakten D-Bus/FFI-Schichten
  - [ ] Beispiel-CLI `dart run example/main.dart` gibt Samples aus
  - [ ] PR enthält Testprotokoll: Windows 11, Ubuntu 24.04 (GNOME, Wayland), Kubuntu oder Fedora KDE (Wayland), eine X11-Sitzung. Was nicht getestet werden konnte, steht offen im PR.

### T05 Handy-Plattform (Android, iOS)

- **Branch:** `feat/t05-mobile-platform`
- **Besitzt:** `packages/weitblick_mobile_platform/`
- **Abhängig von:** T00
- **Umfang:**
  - Android: Foreground Service mit `flutter_foreground_task` (Typ `specialUse`, Begründung im Manifest: Bildschirmzeit für Augenpausen messen). Darin läuft die Engine (Dart Task Handler). Kleines Plugin mit `isInteractive()` (PowerManager) und `isLocked()` (KeyguardManager), daraus `AndroidActivitySource` (Abfrage alle 5 s). Dauerhafte Benachrichtigung: "Weitblick zählt deine Bildschirmzeit", mit Restzeit.
  - `MobileBreakPresenter implements BreakPresenter` mit `flutter_local_notifications`: Erinnerung mit Bild der Eule, Aktionen "Pause starten" und "In 5 Min. erinnern", laufende Fortschritts-Benachrichtigung während der Pause. Kanäle mit Wichtigkeit hoch für Erinnerungen.
  - Kommunikation Service und UI: Engine-State und Aktionen über den Datenkanal von `flutter_foreground_task`, gekapselt in `MobileEngineBridge` (UI-Seite bekommt `Stream<EngineState>` und Methoden wie `skip`, `snooze`).
  - iOS: Keine Hintergrund-Erkennung möglich. `IosReminderScheduler`: plant in den aktiven Zeiten lokale Benachrichtigungen im Intervall (iOS-Grenze 64 ausstehende, höchstens 60 nutzen), plant bei jedem App-Start und per `BGAppRefreshTask` (best effort) neu. Ist die App im Vordergrund: `ForegroundActivitySource` (App sichtbar = aktiv) mit normaler Engine.
  - Berechtigungen: Benachrichtigungen (Android 13+, iOS), Akku-Optimierung ausnehmen (Android, mit Erklärung, nicht erzwingen).
- **Abnahme:**
  - [ ] Bridge und Scheduler mit Fakes getestet (iOS-Planung: richtige Zeiten, Ruhezeiten, Grenze 60)
  - [ ] Beispiel-App: Service starten, Bildschirm aus und an, Samples sichtbar im Log
  - [ ] Testprotokoll im PR: Android 14 oder 15 Gerät oder Emulator, iOS-Simulator für Scheduler

### T06 Einstellungen und Statistik speichern

- **Branch:** `feat/t06-storage`
- **Besitzt:** `packages/weitblick_core/lib/src/storage/`, `packages/weitblick_core/test/storage/`
- **Abhängig von:** T00
- **Umfang:**
  - `JsonSettingsRepository` und `JsonStatsRepository`: reines Dart (`dart:io`), Basisordner wird injiziert (die Apps geben ihn über `path_provider`). Statistik pro Monat in einer Datei (`stats/2026-11.json`), atomar schreiben (temporäre Datei, dann umbenennen).
  - Schema-Version in jeder Datei, Migration vorbereiten. Kaputte Datei: Sicherung anlegen, mit leeren Daten weiter, Fehler loggen.
  - `watch()` für Einstellungen.
  - Export aller Daten als eine JSON-Datei, und "Alle Daten löschen".
- **Abnahme:**
  - [ ] Tests: Roundtrip, Monatsgrenzen, Zeitzonen- und Sommerzeitwechsel (Europe/Berlin), kaputte Datei, gleichzeitiges Schreiben
  - [ ] Kein Flutter-Import im Ordner

### T07 Desktop-App

- **Branch:** `feat/t07-desktop-app`
- **Besitzt:** `apps/desktop/`
- **Abhängig von:** T01, T02, T03, T04, T06
- **Kontext:** `design/screens.md` D1 bis D4, Brand Book
- **Umfang:**
  - Ein Flutter-Fenster, standardmäßig versteckt, mit drei Modi: Popover (D2), Pausen-Karte (D3), Einstellungen (D4). Pakete: `tray_manager`, `window_manager`, `screen_retriever`, `launch_at_startup`.
  - Tray-Icon (D1) mit Icons aus T03, Tooltip, Kontextmenü. Icon-Zustand folgt der Engine (Ring in 8 Stufen).
  - Popover direkt am Tray (Windows: Tray-Bounds; Linux: oben oder unten rechts je nach Panel, über `screen_retriever` schätzen), schließt bei Fokusverlust.
  - Pausen-Karte als `DesktopBreakPresenter implements BreakPresenter`: rahmenlos, immer oben, unten rechts auf dem Hauptbildschirm über der Taskleiste, **ohne den Fokus zu stehlen** (Windows: ohne Aktivierung zeigen; Linux: soweit möglich, sonst Rückfall auf normale Systembenachrichtigung und im PR dokumentieren). Animation zufällig über den Picker, danach "celebrate".
  - Einstellungen D4 mit allen Feldern, Abschnitt "Handy koppeln" sichtbar mit Hinweis "kommt bald" (Phase 2).
  - Einzelinstanz, Autostart (Standard an, abschaltbar), Theme folgt dem System.
  - Engine, `DesktopActivitySource`, Speicher aus T06, Picker aus T03 zusammenstecken. Statistik-Kacheln im Popover.
  - Texte über ARB, Deutsch und Englisch (Englisch, Sprachwahl und Willkommensfenster kamen mit #21).
- **Abnahme:**
  - [ ] Widget-Tests für Popover und Karte in allen Zuständen (mit Fakes)
  - [ ] Integrationstest mit `FakeClock`: Intervall läuft ab, Karte erscheint, Überspringen und Snooze funktionieren
  - [ ] Screenshots im PR: Popover hell/dunkel, Karte laufend/fertig, Einstellungen, jeweils Windows und Linux
  - [ ] Manuell geprüft und im PR notiert: Karte stiehlt beim Tippen in einem Editor nicht den Fokus (Windows, GNOME, KDE)

### T08 Handy-App

- **Branch:** `feat/t08-mobile-app`
- **Besitzt:** `apps/mobile/`
- **Abhängig von:** T01, T02, T03, T05, T06
- **Kontext:** `design/screens.md` M1 bis M6
- **Umfang:**
  - Screens: Start (M1), Pause läuft (M3), Statistik (M4), Einstellungen (M5), Onboarding (M6). Untere Navigation.
  - Läuft **ohne PC**: Geräte-Karte zeigt "Zählt auf diesem Handy" und "Koppeln" (führt in Phase 1 zu einem Hinweis "kommt bald").
  - Android: Service aus T05 beim ersten Start nach Onboarding starten, UI hängt an `MobileEngineBridge`. Benachrichtigungs-Aktionen öffnen M3 bzw. verschieben.
  - iOS: Hinweis-Karte zu den aktiven Zeiten (siehe M1), Planung aus T05, im Vordergrund echte Engine.
  - M3 mit zufälliger Eulen-Animation, Restzeit, Fortschritt, danach "celebrate". Bildschirm bleibt während der Pause an (Wakelock nur dort).
  - Statistik mit `WeekBars` und Monatsansicht.
  - App-Icons aus T03 einbinden.
- **Abnahme:**
  - [ ] Widget-Tests aller Screens hell und dunkel
  - [ ] Onboarding fragt Benachrichtigungen an, erzwingt nichts, Kopplung kommt nicht vor
  - [ ] Screenshots im PR: Android und iOS-Simulator, alle Screens
  - [ ] Manuell auf Android geprüft: Erinnerung kommt nach 20 Minuten Bildschirm an, Bildschirm aus setzt nach 5 Minuten zurück

### T10 Release und Pakete

- **Branch:** `feat/t10-release`
- **Besitzt:** `.github/workflows/release.yml`, `packaging/`, `README.md` (Nutzer-Doku)
- **Abhängig von:** T07, T08
- **Umfang:**
  - Workflow bei Tag `v*`: Windows (Build, Inno-Setup-Installer und ZIP), Linux (AppImage, optional `.deb`), Android (APK und AAB; signiert, wenn Secrets vorhanden, sonst unsigniert mit Hinweis), iOS nur `flutter build ios --no-codesign` als Prüfung.
  - Artefakte an ein GitHub Release hängen, Changelog aus Conventional Commits.
  - `README.md` für Nutzer: Installation je Plattform, Hinweis zu GNOME (AppIndicator-Erweiterung für das Tray-Icon), Android-Akku-Optimierung, iOS-Einschränkung, Datenschutz (alles lokal).
- **Abnahme:**
  - [ ] Test-Tag `v0.1.0-rc.1` erzeugt ein Release mit allen Artefakten
  - [ ] AppImage startet auf Ubuntu 24.04, Installer auf Windows 11 (Protokoll im PR)

### T09 Optionale Kopplung PC und Handy (Phase 2)

- **Branch:** `feat/t09-pairing`
- **Besitzt:** `packages/weitblick_sync/`; in den Apps **nur** den Abschnitt "Koppeln" der Einstellungen und die Geräte-Karte (mit Kevin abstimmen)
- **Abhängig von:** MVP-Release
- **Grundsatz:** Ohne Kopplung ändert sich nichts. Kopplung lässt sich jederzeit lösen, dann laufen beide wieder eigenständig.
- **Umfang:**
  - Transport über ntfy (Standard `https://ntfy.sh`, eigener Server einstellbar). `NtfySyncTransport implements SyncTransport`: Senden per HTTP POST, Empfangen über den JSON-Stream des Topics.
  - Kopplung: Desktop erzeugt zufälliges Topic (128 Bit, base64url) und 32-Byte-Schlüssel, zeigt QR-Code `weitblick://pair?server=...&topic=...&key=...`. Handy scannt (`mobile_scanner`). Schlüssel sicher speichern (`flutter_secure_storage`).
  - Alle Nachrichten Ende-zu-Ende verschlüsselt (AES-256-GCM, Paket `cryptography`). Der Server sieht nur Chiffretext.
  - Ereignisse: `heartbeat` (alle 30 s, solange ein Gerät aktiv ist, mit `worked`), `break_started`, `break_finished` (mit Outcome), `day_summary`.
  - Logik: Bildschirmzeit beider Geräte zählt zusammen (jedes Gerät übernimmt das höhere `worked`, wenn das andere in den letzten 60 s aktiv war). Die Erinnerung zeigt nur das Gerät mit der jüngsten Aktivität, das andere bleibt still. Statistik zeigt eigene und gemeinsame Werte.
  - Android empfängt im bestehenden Foreground Service. iOS empfängt nur, solange die App offen ist, sonst gilt die eigene Planung weiter (in der UI erklären).
- **Abnahme:**
  - [ ] Krypto-Roundtrip und Manipulationserkennung getestet
  - [ ] Zusammenführung mit zwei Fake-Engines und Fake-Transport getestet (Gerätewechsel mitten im Intervall, ein Gerät offline, Entkoppeln)
  - [ ] Entkoppeln löscht Schlüssel und Topic auf beiden Seiten
  - [ ] Ohne Kopplung: keine einzige Netzwerkanfrage (Test)

---

## 4. End-to-End-Checkliste (nach Phase A für Linux, später je Plattform)

- [ ] Desktop ohne Handy: 20 Minuten tippen, Karte erscheint unten rechts, Fokus bleibt im Editor, nach 20 s "Gut gemacht", Statistik +1
- [ ] Desktop: 6 Minuten weg vom PC, Intervall startet neu, keine Karte
- [ ] Desktop: Vollbild mit Eingaben (mindestens alle 5 Minuten), Karte wird höchstens 10 Minuten verschoben
- [ ] Desktop: Vollbild-Video ohne Eingabe, nach 5 Minuten startet das Intervall neu, keine Karte
- [ ] Handy ohne PC (Android): Erinnerung nach 20 Minuten Bildschirm an, Aktion "Pause starten" öffnet M3, Eule animiert
- [ ] iOS: Erinnerungen nur in den aktiven Zeiten, Hinweis-Karte sichtbar
- [ ] Zehn Pausen hintereinander: nie zweimal dieselbe Eulen-Animation
- [ ] "Bewegung reduzieren" an: Eule statisch
- [ ] Ruhezeiten und "Bis morgen aus" funktionieren auf allen Plattformen
- [ ] Dunkles Theme überall lesbar
- [ ] Keine Netzwerkanfragen im MVP (z. B. mit Proxy oder Firewall-Log geprüft)

**Stand Linux (22.12.2026, Ubuntu 26.04, GNOME 50.1, Wayland; Prüfungen vom 17.12. auf arm64, vom 22.12. auf x86_64).** Die Haken oben bleiben offen, bis ein Punkt auf allen Plattformen geprüft ist.

| Punkt | Stand |
| --- | --- |
| 20 Minuten tippen, Karte, Fokus, Statistik | teilweise: Karte unten rechts, "Gut gemacht" und Statistik mit "Pause jetzt" geprüft, Fokus in #9 von Hand; ein echtes Intervall von 20 Minuten fehlt |
| 6 Minuten weg, Intervall startet neu | geprüft: fünf reale Minuten Leerlauf; sechs Minuten mit simulierter Uhr |
| Vollbild verschiebt höchstens 10 Minuten | teilweise: nach einem Neustart war die GNOME-Erweiterung aktiv, und das AppImage bekam für ein natives Wayland-Fenster im Fokus nacheinander "nein, ja, nein"; mit synthetischen Eingaben und GTK-Testfenstern kam die Karte nach dem Schlummern eine Sekunde nach Vollbildende oder nach 9:59 Minuten Aufschub; ein echtes Intervall mit Videoplayer fehlt |
| Vollbild-Video ohne Eingabe | Verhalten festgelegt (Leerlauf geht vor); mit echtem Videoplayer nicht geprüft |
| Autostart mit Tray nach Neustart | geprüft mit Pfad ohne Leerzeichen; Pfad mit Leerzeichen per Test (`gio launch`) und mit dem Autostart-Generator von systemd, nicht mit echter Anmeldung |
| Nie zweimal dieselbe Animation | geprüft: 33 Pausen hintereinander ohne Wiederholung |
| "Bewegung reduzieren" | nur per Test |
| Ruhezeiten und "Bis morgen aus" | nur per Test |
| Dunkles Theme lesbar | geprüft: Popover, Karte, oberer Teil der Einstellungen |
| Keine Netzwerkanfragen | kein Netzwerkcode in App und Paketen, keine offene Verbindung bei laufender App; zwei überwachte Erststarts und eine Pause ohne Internet- oder DNS-Verbindung; kein Langzeit-Log |

**Releaseprüfung (22.12.2026, `main` 68be856, x86_64):** kein Absturz, aber Korrekturen vor dem stabilen Tag nötig. Sie entstehen auf `fix/linux-release-qa` (Leerlauf und "Pause jetzt", Speichern beim Beenden, "Bis morgen aus" über Neustarts, Tastaturfokus und Reglernamen, Autostart-Pfade, Dokumentation). Die Tabelle beschreibt den Stand vor diesen Korrekturen, außer beim Autostart-Pfad. Danach braucht es einen neuen Release Candidate und eine erneute Prüfung.

**Prüfung von `v0.1.0-rc.3` (23.12.2026, veröffentlichtes AppImage, x86_64, GNOME 50.1 auf Wayland):** bestanden, die Korrekturen sind enthalten. Geprüft in eigenen Headless-Sitzungen mit echten Wartezeiten und synthetischen Eingaben. Das ergänzt die Tabelle:

- Echtes Intervall von 20 Minuten: Karte erscheint, Fokus bleibt im Texteditor, "Gut gemacht", Statistik +1.
- Nach 10 Minuten Arbeit 6 Minuten weg: Intervall startet neu, keine Karte. "Pause jetzt" direkt nach dem Leerlauf läuft volle 20 Sekunden.
- Vollbild mit GTK-Fenster und mit laufendem GStreamer-Video (über XWayland): Karte erst nach Vollbildende. Bleibt das Vollbild, kommt sie nach 10 Minuten Aufschub.
- "1 Stunde aus" mit Fortsetzen, "Bis morgen aus" über einen Neustart und Ruhezeiten funktionieren.
- "Bewegung reduzieren" wirkt mit laufendem Desktop-Portal. Ohne Portal animiert die Eule trotz der Systemeinstellung (Folgearbeit).

Nicht geprüft: KDE Plasma, eine native X11-Sitzung, GNOME 45 bis 49, das AppImage der Releaseprüfung auf arm64 (nur statisch), echter Sperrbildschirm und Suspend (auch nicht mit `v0.1.0-rc.3`), mehrere Monitore, Skalierung, Ton, Orca, Langzeitbetrieb.
