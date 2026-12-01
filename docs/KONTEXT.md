# Kontext: Wie Weitblick entstanden ist

Zusammenfassung des Planungs-Chats (30.11.2026), damit Agents wissen, **warum** Dinge so sind, wie sie in `TASKS.md`, `CLAUDE.md` und `design/` stehen. Bei Widersprüchen gelten `TASKS.md` und `design/`.

## Ausgangslage

- Kevin war beim Optiker. Empfehlung: die 20-20-20-Regel (alle 20 Minuten Bildschirmarbeit 20 Sekunden lang auf etwas in etwa 6 Metern Entfernung schauen), weil die Augen durch Bildschirmarbeit stark belastet sind.
- Ziel: eine App für Windows und Linux plus eine Handy-App, die an diese Pausen erinnert.
- Kevin kennt C#/.NET und Flutter. Entscheidung: **Flutter für alle vier Plattformen**, eine Codebasis.

## Name

- **Weitblick.** Der Name ist die Anweisung selbst: den Blick weit machen.
- Englische Namen (GlanceAway, Pause20, Tweny, 20-20-20-Varianten) sind in den Stores schon vergeben.
- Verworfene Alternativen: Fernsicht, Horizont, Augenblick.
- Slogan: "20 Minuten Fokus. 20 Sekunden Horizont."

## Design-System

- Quelle der Wahrheit: `design/tokens.json` und `design/brand-book.md`.
- Farbidee: **Kieferngrün (`pine`)** für die ruhige Fokusphase, **Bernstein (`horizon`)** nur im Pausenmoment (wie eine tiefe Sonne am Horizont), **Himmelblau (`sky`)** für Ferne und Illustration. Hell und dunkel gleichwertig.
- Schriften: Bricolage Grotesque (Titel), Atkinson Hyperlegible Next (Text, bewusst wegen maximaler Lesbarkeit, passt zu einer Augen-App), Atkinson Hyperlegible Mono (Timer, damit Ziffern nicht springen).
- Fokus und Pause unterscheiden sich in der Helligkeit, nicht nur im Farbton (Farbsehschwäche).

## Maskottchen: die Eule

- Kevin wollte ein Maskottchen ähnlich dem Pixel-Männchen von Claude Code, aber eigenständig. Asset-Packs wurden verworfen, weil die Figur dann in vielen Apps auftaucht.
- Warum Eule: Augen sind das Hauptmerkmal, und **Eulen sind weitsichtig** (in die Ferne sehr scharf, ganz nah kaum). Sie sind für Weitblick gebaut, nicht für Bildschirme. Das ist die Markengeschichte und steht so im Brand Book.
- Verworfene Alternativen: Erdmännchen, Chamäleon, Leuchtturm.
- Pixel-Art, 16x16 (statisch) bzw. 20x20 (Animationen mit Platz für Hüpfer, Flügel, Funkeln). Zustände: Fokus (schaut auf den Bildschirm), Weitblick (schaut in die Ferne), Blinzeln (pausiert).
- Die Eule ist ein stiller Begleiter, kein Coach: keine Sprechblasen, kein Name in der Oberfläche. Texte dürfen sich auf sie beziehen ("Die Eule schaut schon raus. Du auch?"). Der Fakt wird einmal erklärt, im Onboarding.

## Animationen: nicht immer dasselbe

- Kevins Wunsch: Die Eule soll nicht jede Pause gleich aussehen.
- Fünf Pausen-Animationen (Umschauen, Hüpfen, Flügel, Zwinkern, Ausschau), zufällig gewichtet, **nie zweimal hintereinander dieselbe**.
- Selten (Gewicht 2, etwa jede 50. Pause): **Kopf drehen**. Hintergrund: Echte Eulen können ihren Kopf bis zu 270 Grad drehen, weil sie ihre Augen nicht bewegen können.
- Nach einer geschafften Pause: Animation "Geschafft" (Hüpfer mit Funkeln).
- Alles definiert in `design/maskottchen/weitblick-eule-animationen.json` plus Sprite Sheet.

## Pause auf dem Desktop: Karte statt Vollbild

- Erster Entwurf war ein Vollbild-Overlay. **Kevin wollte das nicht**: Es soll nur eine Benachrichtigung aufgehen.
- Jetzt: kleine Karte unten rechts, immer im Vordergrund, **stiehlt nie den Fokus**, schließt sich nach der Pause selbst.
- Idee für später (nicht beauftragt): Vollbild als optionaler "Strenger Modus" in den Einstellungen.

## Handy und PC: beide eigenständig, Kopplung optional

- **Kevins Vorgabe: Die Handy-App muss komplett ohne PC funktionieren.** Desktop genauso.
- Kopplung ist ein optionales Zusatzfeature in Phase 2 (T09). Wenn gekoppelt: Bildschirmzeit beider Geräte zählt zusammen, die Erinnerung kommt auf dem Gerät, das gerade benutzt wird.
- Gewählter Weg für die Kopplung: ntfy (öffentlich oder selbst gehostet), QR-Code zum Koppeln, Ende-zu-Ende verschlüsselt. Begründung: kein eigener Server nötig, Firebase würde Server-Zugangsdaten im Desktop-Client erfordern.

## Technische Grenzen (bewusst akzeptiert)

- **iOS** erlaubt keine Erkennung im Hintergrund, ob das Handy gerade benutzt wird. Deshalb dort: Erinnerungen im Intervall innerhalb festgelegter aktiver Zeiten. Android misst echt, über einen Foreground Service mit dauerhafter Benachrichtigung.
- **Linux:** Leerlauf-Erkennung hängt vom Desktop ab (GNOME, KDE, X11), daher mehrere Backends mit Rückfall. Ob die Karte den Fokus nicht stiehlt, muss manuell geprüft werden. GNOME braucht die AppIndicator-Erweiterung fürs Tray-Icon.

## Grundsätze

- Keine Server, kein Tracking, alle Daten lokal.
- Deutsch, per Du, freundlich, keine Schuldgefühle ("3 Pausen übersprungen, kein Problem").
- Lesen ohne Tastatureingabe zählt als Bildschirmzeit. Erst längerer Leerlauf (Standard 5 Minuten) setzt das Intervall zurück.

## Wo die Originale liegen

Design-System und Mockups wurden als Artefakte in Claude angelegt (nur für Kevin sichtbar, Agents können sie nicht öffnen; alles Nötige ist in `design/` kopiert bzw. in `design/screens.md` beschrieben):

- Design System: https://claude.ai/artifact/RVGxPpoT82cRXvhPQNLT3C
- Mockups (Tray-Popover, Pausen-Karte, Handy Start, Handy Erinnerung): https://claude.ai/artifact/JUcFSA7BdS4JZRhVKMA8gr
