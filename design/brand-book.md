# Weitblick

**20 Minuten Fokus. 20 Sekunden Horizont.**

Weitblick erinnert dich an die 20-20-20-Regel: Alle 20 Minuten Bildschirmzeit für 20 Sekunden etwa 6 Meter weit in die Ferne schauen. Weitblick ist als Tray-App für Linux und Windows und als Smartphone-App gedacht; die Linux-App gibt es bereits, Windows und Handy sind geplant. Desktop und Handy funktionieren komplett eigenständig. Optional lassen sich PC und Handy koppeln, dann zählt die Bildschirmzeit beider Geräte zusammen und die Erinnerung kommt auf dem Gerät, das du gerade benutzt.

Dies ist ein kleines erstes Design System, frei entworfen (es gab keine bestehende Marke als Quelle). Die Komponenten liegen in `packages/weitblick_ui`, ein Logo folgt später.

## Idee

Der Name ist die Anweisung: den Blick weit machen. Die Marke spielt mit zwei Zuständen:

- **Fokus (pine):** ruhig, dunkelgrün, zurückhaltend. So sieht Weitblick 20 Minuten lang aus, fast unsichtbar.
- **Pause (horizon):** warmes Bernstein, wie eine tiefstehende Sonne am Horizont. Diese Farbe erscheint nur im Pausenmoment und ist deshalb sofort erkennbar.
- **Ferne (sky):** ein blasses Himmelblau für Illustrationen und leere Zustände, nie für Bedienelemente.

## Stimme und Texte

Kurz, freundlich, auf Deutsch per Du. Die englische Fassung hat denselben Ton. Keine Ausrufezeichen-Kaskaden, keine Schuldgefühle, kein Gesundheits-Pathos.

- Do: "Zeit für Weitblick. Schau 20 Sekunden aus dem Fenster."
- Do: "Gut gemacht. Weiter geht's in 20 Minuten."
- Do: "Heute 14 Pausen gemacht."
- Don't: "ACHTUNG! Deine Augen sind überlastet!!"
- Don't: "Du hast 3 Pausen verpasst." (stattdessen: "3 Pausen übersprungen, kein Problem.")

Buttons beginnen mit dem Verb: "Pause starten", "Später erinnern", "Überspringen".

**"Pause" heißt nur die Augenpause.** Das Wort steht ausschließlich für die 20 Sekunden in die Ferne, damit es sein Signal behält. Wer Weitblick eine Weile ruhen lässt, schaltet die Erinnerungen **aus**: "Erinnerungen 1 Stunde aus", "Bis morgen aus", Chip "Aus", Tooltip "Weitblick ist aus bis 15:12", zurück mit "Fortsetzen". Nie "pausieren" oder "Pausiert" für das Aussetzen der App.

## Farben

| Token | Rolle |
| --- | --- |
| `surface`, `surface-raised` | Grund und Karten |
| `ink`, `ink-muted` | Text |
| `pine`, `on-pine`, `pine-soft` | Marke, Fokusphase, primäre Aktion |
| `horizon`, `on-horizon`, `horizon-soft` | ausschließlich der Pausenmoment |
| `sky` | Ferne, Illustration, Onboarding |
| `danger` | Fehler, Löschen |
| `shadow` | Schatten schwebender Karten (Popover, Pausen-Karte), in beiden Themes dunkel, nur mit wenig Deckkraft |

Regeln:

- `horizon` taucht nur auf, wenn eine Pause fällig ist oder läuft. Wenn alles amber ist, verliert die Erinnerung ihre Wirkung.
- Text auf `pine` ist `on-pine`, Text auf `horizon` ist `on-horizon`. Alle Textpaare erreichen in beiden Themes mindestens 4.5:1.
- Dunkel ist kein Nachgedanke: Viele nutzen die Desktop-App abends. Beide Themes sind gleichwertig, die App folgt dem System.
- Fokus und Pause unterscheiden sich in Helligkeit, nicht nur im Farbton (dunkles Grün gegen helles Bernstein), damit es auch bei Farbsehschwäche funktioniert.

## Typografie

- **Bricolage Grotesque** (`display`) für Titel, Onboarding und den Namen. Charaktervoll, aber nie für Fließtext.
- **Atkinson Hyperlegible Next** (`sans`) für alles Lesbare. Die Schrift wurde für maximale Lesbarkeit entwickelt, passend zu einer App für die Augen.
- **Atkinson Hyperlegible Mono** (`mono`) für Timer und Zahlen, damit Ziffern beim Herunterzählen nicht springen.

Stile: `display`, `title`, `heading`, `body`, `body-sm`, `label`, `timer`, `timer-sm`. Mindestgröße für Text ist 13px (`label`).

## Abstände und Formen

4px-Raster (`space-1` bis `space-12`). Weiche, aber nicht kindliche Ecken: `radius-md` für Buttons und Karten, `radius-lg` für das Pausen-Overlay, `radius-full` für Pills und den Fortschrittsring.

## Kernmomente der App

1. **Tray / Menüleiste (Desktop):** kleines Ring-Icon, das sich in `pine` über 20 Minuten füllt. Klick (unter Linux der Menüeintrag "Weitblick öffnen") öffnet ein Popover auf `surface-raised` mit `timer-sm`, "Pause jetzt starten" und "Erinnerungen 1 Stunde aus". Ist ein Handy gekoppelt, zeigt es "Handy verbunden"; sonst nichts (die Kopplung ist optional und steht in den Einstellungen).
2. **Erinnerung:** System-Notification bzw. Push auf dem Handy, Akzent `horizon`, Eule im Zustand Weitblick. Text: "Zeit für Weitblick".
3. **Pausen-Karte (Desktop):** Kein Vollbild. Unten rechts erscheint eine Karte auf `surface-raised` (`radius-lg`): links die animierte Eule auf `horizon-soft`, daneben "Zeit für Weitblick" und "Schau 20 Sekunden auf etwas, das mindestens 6 Meter weg ist.", darunter ein Fortschrittsbalken in `horizon` mit Restzeit in `mono`. Aktionen: "Überspringen", "In 5 Min. erinnern". Danach kurz "Gut gemacht", dann schließt sich die Karte selbst. Die Karte nimmt nie den Fokus, du kannst weiterarbeiten.
4. **Statistik:** Tagesbalken in `pine`, Pausen-Marker in `horizon`.

## Die Eule: unsere Geschichte

Eulen sind weitsichtig. In die Ferne sehen sie hervorragend, ganz nah vor dem Schnabel können sie dagegen kaum scharf stellen. Sie sind von Natur aus für Weitblick gebaut, nicht für Bildschirme. Genau das ist die Botschaft der App: Deine Augen brauchen regelmäßig die Ferne.

Deshalb ist eine kleine Pixel-Eule das Gesicht von Weitblick (Ordner `design/mascot/`). Sie macht jede Pause mit und zeigt mit ihren Augen, was gerade passiert:

- **Fokus** (`focus`): schaut auf den Bildschirm. Die 20 Minuten Arbeit.
- **Weitblick** (`far`): schaut in die Ferne. Die Erinnerung und die 20 Sekunden Pause.
- **Blinzeln** (`blink`): Augen zu. Erinnerungen aus, Feierabend, leere Zustände.

In der Pause macht die Eule vor, was du tun sollst: Sie hebt den Blick und schaut in die Ferne. Damit das nicht langweilig wird, macht sie es nicht immer gleich. Bei jeder Pause wählt die App zufällig eine von fünf Animationen (Umschauen `lookAround`, Hüpfen `hop`, Flügel `flap`, Zwinkern `wink`, Ausschau `lookout`), nie zweimal hintereinander dieselbe. Ganz selten (etwa jede 50. Pause) dreht sie den Kopf einmal komplett nach hinten (`headTurn`). Auch das ist echt: Eulen können ihren Kopf um bis zu 270 Grad drehen, weil sie ihre Augen nicht bewegen können. Nach einer geschafften Pause hüpft sie kurz vor Freude (Animation `celebrate`).

Die Eule spricht nicht in eigenen Sprechblasen und hat keinen Namen in der Oberfläche. Sie ist ein stiller Begleiter, kein Coach. Texte dürfen sich aber auf sie beziehen:

- "Die Eule schaut schon raus. Du auch?"
- "Eulen sehen in die Ferne am besten. Deine Augen auch."
- "Kurz die Eule machen: 20 Sekunden in die Ferne."

Ein einziges Mal darf der Fakt erklärt werden, im Onboarding oder unter "Über Weitblick": "Eulen sind weitsichtig. Darum ist sie unser Maskottchen."

## App-Icon

Das App-Icon zeigt die Eule im Zustand Weitblick auf `sky`, mit abgerundeten Ecken (`weitblick-app-icon-1024.png`).

Ein Wortlogo gibt es noch nicht: Der Name steht in Bricolage Grotesque, 700, in `ink`.

## Icons

Linien-Icons, 24px, 1.75px Strich, runde Enden, `currentColor`. Eine freie Bibliothek wie Lucide passt dazu.
