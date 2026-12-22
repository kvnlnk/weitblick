# Screens

Beschreibung der Mockups, nach denen gebaut wird. Eulen-Größen sind Vielfache von 20 px, weil `OwlSprite` aus dem 20x20-Sprite-Sheet zeichnet. Farben und Größen als Token-Namen aus `tokens.json`. Alle Texte sind Vorschläge im Ton des Brand Books; die gültigen Texte (Deutsch und Englisch) stehen in den ARB-Dateien.

Stand: D1 bis D5 sind unter Linux umgesetzt. Windows und alle Handy-Screens (M1 bis M6) sind geplant.

## Desktop

### D1 Tray-Icon (Windows Infobereich, Linux AppIndicator)

- 16 bzw. 24 px. Ring in `pine` (dunkles Theme: Wert aus `pine` dark) auf Track `pine-soft`, der sich über das Arbeitsintervall füllt. In der Mitte die Eule (Frame "focus").
- Pause fällig: Ring und Eule wechseln auf "far", Ring in `horizon`.
- Erinnerungen aus: Eule "blink", Ring leer mit gestricheltem Track, damit sich der Umriss vom leeren Fokus-Ring unterscheidet.
- Tooltip: "Weitblick: noch 07:36 bis zur Pause" bzw. "Weitblick ist aus bis 15:12".
- Linksklick: Popover D2. Rechtsklick: Kontextmenü je nach Zustand. Unter Linux melden die Panels keine Klicks auf das Icon, dort öffnet jeder Klick das Menü; sein erster Eintrag "Weitblick öffnen" führt zum Popover. Fokus (auch Erholung, Ruhezeit): Pause jetzt, 1 Stunde aus, Bis morgen aus. Pause läuft: Überspringen, In 5 Min. erinnern, 1 Stunde aus, Bis morgen aus (die Karte nimmt nie den Fokus, das Menü ist der Weg ohne Maus). Aus: Fortsetzen, 1 Stunde aus, Bis morgen aus. "Bis morgen" heißt bis zum nächsten 04:00 und übersteht einen Neustart. Darunter immer Einstellungen, Beenden.

### D2 Tray-Popover (340 px breit)

Öffnet direkt am Tray-Icon; unter Linux rechts am Rand des Panels (oben oder unten), weil die Position des Icons dort nicht bekannt ist. Ohne Tray öffnet es sich beim Start, ein erneuter Start der App holt es wieder hervor. Karte `surface-raised`, Rand `line`, `radius-lg`, Padding `space-4`, Abstände `space-4`. Das Fenster ist so hoch wie sein Inhalt (auch bei großer Systemschrift); der transparente Rand um die Karte lässt Klicks durch.

1. Kopf: Eule 40 px (Frame "focus") | "Weitblick" (`heading`) mit Unterzeile "Du bist im Fokus" (`body-sm`, `ink-muted`) | Chip "Fokus" (`label`, `pine-soft` Grund, `pine` Text, `radius-full`).
2. Fortschritt: Feld `surface`, `radius-md`. Ring 112 px, Strich 10 px, `pine` auf `pine-soft`, Restzeit in der Mitte (`timer-sm`, "07:36"). Daneben "bis zur nächsten Pause" (`body`, fett) und "um 14:20 Uhr schaust du 20 Sekunden in die Ferne." (`body-sm`, `ink-muted`).
3. Buttons untereinander, 44 px hoch, `radius-md`: "Pause jetzt starten" (primär, `pine`/`on-pine`), "Erinnerungen 1 Stunde aus" (sekundär, Rand `line`).
4. Zwei Kacheln: Zahl in `mono` 22 px + Beschriftung `label` `ink-muted`: "14 Pausen heute", "4:52 Std. Bildschirmzeit" (nur die Ziffern in `mono`, die Einheit "Std." in `label`).
5. Fußzeile: links Status der Kopplung **nur wenn gekoppelt** ("Handy verbunden" mit Punkt in `pine`), rechts Link "Einstellungen" (Text bündig mit der Inhaltskante).

Zustände:

- Aus (Erinnerungen ausgeschaltet): Chip "Aus", keine Unterzeile. Im leeren Ring die Uhrzeit, ab der Weitblick wieder erinnert ("15:12"), daneben "bis dahin keine Erinnerungen" und "Danach zählt Weitblick wieder mit." Button "Fortsetzen". Die Uhrzeit steht nur einmal da.
- Pause läuft: Restsekunden statt Minuten in `horizon`, Eule animiert, Unterzeile "Die Eule schaut schon raus." Wie auf der Karte D3 nur "Überspringen" als Text-Button, der Countdown führt.

### D3 Pausen-Karte (kein Vollbild)

Erscheint unten rechts über der Taskleiste, 400 px breit, so hoch wie ihr Inhalt, immer im Vordergrund, **nimmt nie den Tastaturfokus** (Überspringen und Erinnern gehen deshalb auch über das Tray-Menü). Karte `surface-raised`, `radius-lg`, Padding `space-4`. Kante: weicher Schatten in `shadow` (in beiden Themes dunkel) mit Rand `line`; auf Linux, wo halbtransparente Fensterpixel nicht zuverlässig ankommen, ohne Schatten mit Rand `ink-muted` bei 50 %. Der transparente Rand um die Karte lässt Klicks durch. Bei großer Schrift rutschen die Buttons untereinander.

- Laufend: links Feld 96x96 px in `horizon-soft`, `radius-md`, darin die Eule 80 px mit zufällig gewählter Animation (Regel in `mascot/weitblick-owl-animations.json`). Rechts "Zeit für Weitblick" (`heading`) und "Schau 20 Sekunden auf etwas, das mindestens 6 Meter weg ist." (`body-sm`, `ink-muted`). Darunter Fortschrittsbalken 8 px, `horizon` auf `horizon-soft`, rechts daneben Restzeit "0:14" (`mono` 16 px). Unten rechts Buttons "Überspringen" (Text-Button, `ink-muted`) und "In 5 Min. erinnern" (Rand).
- Fertig: Feld in `pine-soft`, Animation "celebrate", Titel "Gut gemacht", Text "Weiter geht's in 20 Minuten." Schließt sich nach 4 Sekunden selbst.
- Erscheint mit kurzem Einblenden von unten (200 ms), bei "Bewegung reduzieren" ohne Bewegung.

### D4 Einstellungen (Fenster 560x640)

Abschnitte: Rhythmus (Arbeitsintervall 15 bis 60 min, Standard 20; Pausenlänge 10 bis 60 s, Standard 20; Leerlauf zählt als Pause ab 5 min), Ruhezeiten (Von/Bis, Wochentage), Verhalten (Autostart, Erinnerung verschieben bei Vollbild-Apps, Ton an/aus), Darstellung (System/Hell/Dunkel; Sprache Automatisch/Deutsch/English, wirkt sofort), **Handy koppeln (optional)** mit Erklärung und Chip "kommt bald" (der Button "Koppeln" mit QR-Code kommt erst mit Phase 2, bis dahin kein toter Button), Über Weitblick (Version, Eulen-Fakt, Datenschutz, einklappbare "Technische Details" mit Leerlauf-, Sperr- und Vollbild-Erkennung, Lizenzen). Fehlt eine Erkennung, steht in Klartext, was das bedeutet. Leerlauf geht vor Vollbild: Nach 5 Minuten ohne Eingabe startet das Intervall neu, auch bei einem Video im Vollbild; die Grenze von 10 Minuten greift nur, solange Eingaben kommen. Abschnittstitel in `heading`, Regler ohne Stop-Punkte und bündig mit ihren Beschriftungen, ausgeschaltete Schalter mit Rand `ink-muted` (3:1). Ruhezeiten: Der letzte Wochentag lässt sich nicht abwählen.

### D5 Willkommen (erster Start, Fenster wie D4)

Erscheint nur auf neuen Installationen; wer schon Einstellungen oder Statistik hat, überspringt es. Bis zur Bestätigung zählt Weitblick nicht.

1. Feld in `sky`, `radius-md`, darin die Eule 80 px (Frame "far").
2. "Willkommen bei Weitblick" (`title`), die 20-20-20-Regel in zwei Sätzen (`body`) und der Hinweis, wo die Eule zu finden ist (`body-sm`, `ink-muted`). Ohne Tray steht dort stattdessen, dass ein erneuter Start das Fenster öffnet.
3. Karte mit Sprache (wirkt sofort) und "Mit dem System starten".
4. Unten rechts "Pause ausprobieren" (Rand) und "Loslegen" (primär). Beide speichern; die erste startet gleich eine echte Pause. Fenster schließen beendet die App, ohne zu speichern. Schlägt das Speichern fehl, steht der Grund in `danger` darüber und ein neuer Versuch ist möglich.

## Handy

### M1 Start (390x844 als Referenz)

Grund `surface`, Padding `space-6`/`space-4`.

1. Kopf: "Weitblick" (`title`, Display-Schrift) | Chip "Fokus".
2. Ring 200 px, Strich 14 px, `pine` auf `pine-soft`, Eule 100 px (Frame "focus") in der Mitte. Darunter "07:36" (`timer-sm`) und "bis zur nächsten Pause" (`body-sm`, `ink-muted`).
3. Geräte-Karte: Standard (nicht gekoppelt): Handy-Icon, "Zählt auf diesem Handy", Unterzeile "Optional: PC koppeln für gemeinsame Zeit", Link "Koppeln". Gekoppelt: Monitor-Icon, "Mit deinem PC verbunden", "Bildschirmzeit von PC und Handy zusammen", Punkt in `pine`.
4. Drei Kacheln: "14 Pausen", "2 übersprungen", "4:52 Std. Schirm".
5. Karte "Pausen, letzte 7 Tage": 7 Balken, heute in `pine`, Rest `pine-soft`, Wochentagskürzel darunter.
6. Untere Navigation (76 px): Heute, Statistik, Einstellungen (Linien-Icons 24 px, aktiv in `pine`).

iOS zusätzlich: Hinweis-Karte, wenn Hintergrund-Erkennung nicht möglich ist: "Auf dem iPhone erinnert Weitblick in deinen aktiven Zeiten alle 20 Minuten." mit Link zu den aktiven Zeiten.

### M2 Erinnerung (Systembenachrichtigung)

- Titel "Zeit für Weitblick", Text abwechselnd aus dem Brand Book (z. B. "Die Eule schaut schon raus. Du auch? 20 Sekunden in die Ferne."), großes Bild: Eule "far" (Android BigPicture/Large Icon, iOS Attachment).
- Aktionen: "Pause starten" (öffnet M3), "In 5 Min. erinnern".

### M3 Pause läuft

Bottom Sheet oder Vollbild-Seite **in der App** (das Handy darf hier groß sein, man legt es ja weg): Grund `horizon-soft` (dunkel: Wert aus dem dunklen Theme), Eule 160 px mit zufälliger Animation, Restzeit `timer`, Fortschrittsbalken `horizon`, Text "Leg das Handy weg und schau aus dem Fenster." Danach "Gut gemacht" mit Animation "celebrate". Android zusätzlich: laufende Benachrichtigung mit Fortschritt, damit die Pause auch bei ausgeschaltetem Bildschirm zählt.

### M4 Statistik

Wochen- und Monatsansicht: Pausen gemacht/übersprungen pro Tag, aktive Bildschirmzeit, längste Serie ohne übersprungene Pause. Nur lokale Daten.

### M5 Einstellungen

Wie D4, angepasst: Rhythmus, aktive Zeiten (Pflicht auf iOS), Ruhezeiten, Benachrichtigungen (Ton, Vibration), Darstellung, **PC koppeln (optional)** mit QR-Scanner (Phase 2), Über Weitblick.

### M6 Onboarding (3 Seiten)

1. Eule "focus": "Alle 20 Minuten 20 Sekunden in die Ferne. Das entlastet deine Augen."
2. Eule "far": "Eulen sind weitsichtig. Darum ist sie unser Maskottchen."
3. Berechtigungen: Benachrichtigungen (und auf Android der Hinweis zur dauerhaften Benachrichtigung). Button "Los geht's". Kein Zwang zur Kopplung.
