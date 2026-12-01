# Weitblick

Erinnert an die 20-20-20-Regel: alle 20 Minuten Bildschirmzeit für 20 Sekunden in mindestens 6 Meter Entfernung schauen. Eine Flutter-Codebasis für Windows, Linux, Android und iOS. Desktop und Handy funktionieren jeweils **komplett eigenständig**. Die Kopplung PC und Handy ist ein optionales Zusatzfeature.

Bevor du etwas an der Oberfläche baust: Lies `design/brand-book.md`, `design/screens.md` und `design/mascot/README.md`. Die Aufgabenliste und die Reihenfolge stehen in `TASKS.md`.

## Repo-Struktur

```
apps/
  desktop/          Flutter-App für Windows und Linux (Tray, Popover, Pausen-Karte)
  mobile/           Flutter-App für Android und iOS (später)
packages/
  weitblick_core/   reines Dart: Timer-Logik, Zustände, Eulen-Auswahl, Einstellungen, Statistik, Verträge (abstrakte Klassen)
  weitblick_ui/     Design-Tokens (generiert), Theme hell/dunkel, gemeinsame Widgets, OwlSprite
  weitblick_desktop_platform/  Leerlauf-Erkennung Windows/Linux (dart:ffi, D-Bus)
  weitblick_mobile_platform/   Bildschirm-Aktivität Android (Foreground Service), iOS-Fallback (später)
  weitblick_sync/   optionale Kopplung PC und Handy (Phase 2, später)
design/             Quelle der Wahrheit für Tokens, Brand Book, Screens, Maskottchen
tool/               Skripte (Token-Generator, Icon-Generator)
```

Monorepo mit **melos**. Befehle immer über melos:

- `melos bootstrap`
- `melos run analyze` (flutter analyze, keine Warnungen erlaubt)
- `melos run test` (alle Tests)
- `melos run format` (dart format, Zeilenlänge 100)
- `melos run gen` (Tokens aus `design/tokens.json` neu erzeugen, kommt mit T02)

## Regeln für jede Änderung

- **Verträge zuerst:** Pakete reden nur über die abstrakten Klassen in `packages/weitblick_core/lib/src/contracts/`. Ändere einen Vertrag nie stillschweigend. Wenn du einen ändern musst: eigener kleiner PR, im PR-Text begründen.
- **Dateibesitz:** Jeder Task in `TASKS.md` nennt die Ordner, die er besitzt. Fasse fremde Ordner nicht an. Brauchst du dort etwas, beschreibe es im PR unter "Folgearbeit".
- **Logik ohne Flutter:** Alles, was rechnet oder entscheidet, liegt in `weitblick_core` und ist mit `package:test` getestet. Zeit immer über einen injizierten `Clock` (nie `DateTime.now()` direkt) und Takte über einen injizierten `Ticker` (nie `Timer` direkt), damit Tests deterministisch sind. `FakeClock` aus `testing.dart` ist beides.
- **Sprache im Code:** Kommentare, Dartdoc, Testnamen, pubspec-/Skript-Beschreibungen und Commit-Messages auf **Englisch**. Deutsch nur in Texten, die Nutzer sehen (ARB).
- **Dart 3.14:** Konstruktoren in der neuen Kurzform (`const new(...)`, `new named(...)`), der Linter verlangt das.
- **Tokens nicht von Hand:** Farben, Schriftgrößen, Abstände und Radien kommen aus dem generierten Code in `weitblick_ui`. Keine Hex-Werte im App-Code.
- **Bernstein (`horizon`) nur in der Pause.** Siehe Brand Book.
- **Eule:** Immer pixelgenau (`FilterQuality.none`), nur ganzzahlige Skalierung. Wenn das System "Bewegung reduzieren" meldet: statisches Frame statt Animation.
- **Offline und privat:** Keine Analytics, kein Tracking, kein eigener Server. Daten bleiben lokal. Schriften werden als Assets gebündelt (OFL-Lizenzen mitliefern), nie zur Laufzeit geladen.
- **Texte:** Deutsch, per Du, über ARB-Dateien (`flutter gen-l10n`), damit Englisch später leicht dazukommt. Ton laut Brand Book: kurz, freundlich, kein Schuldgefühl.
- **Barrierefreiheit:** Semantics-Labels für Icon-Buttons und die Eule, Touch-Ziele mindestens 44 px, Kontrast laut Tokens.

## Git und PRs

- Branch pro Task: `feat/tNN-kurzname` (z. B. `feat/t01-core-engine`), von `origin/main`.
- **Parallel arbeiten:** Tasks, die nicht voneinander abhängen (Zeile "Abhängig von" in `TASKS.md`), dürfen gleichzeitig laufen, je Task ein eigener Worktree und eine eigene Claude-Sitzung: `git worktree add ../weitblick-tNN -b feat/tNN-kurzname origin/main`, dort `melos bootstrap`. Die Dateibesitz-Regel gilt dann besonders streng. Konflikte in gemeinsam genutzten Dateien (`pubspec.yaml`, `pubspec.lock`, ARB) löst der später gemergte PR per Rebase. Nach dem Merge: `git worktree remove ../weitblick-tNN`.
- Conventional Commits auf Englisch (`feat:`, `fix:`, `test:`, `chore:`, `docs:`). **Keine** `Co-Authored-By`-Zeilen und keine Claude-Attribution in Commits oder PRs.
- Jeder PR wird automatisch von Claude reviewt (`.github/workflows/claude-code-review.yml` mit dem gepinnten Befehl `.claude/commands/pr-review.md`, einmal pro neuem Commit); `@claude` in Kommentaren startet `claude.yml` (nur Owner/Collaborators). Zusätzlich reviewt CodeRabbit (Profil "chill", siehe `.coderabbit.yaml`).
- **Review-Funde:** Bugs und alles ab "Major" werden im PR behoben (test-first). "Minor", "Trivial" und Architektur-Hinweise nicht: unter "Folgearbeit" im PR-Text notieren und im PR-Kommentar kurz sagen, warum. Ausnahme: Der Fix ist eine Zeile.
- Vor dem PR: `git fetch origin && git rebase origin/main`, dann `melos run analyze` und `melos run test` lokal grün.
- PR mit `gh pr create --base main`. Titel: `[TNN] Kurzbeschreibung`. Text nach `.github/pull_request_template.md`: Was, Wie getestet, Abnahmekriterien abgehakt, Screenshots bei UI, Folgearbeit.
- Keine Force-Pushes auf `main`, keine Merges ohne grüne CI.
