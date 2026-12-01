# Maskottchen: die Weitblick-Eule

Eine 16x16-Pixel-Eule in den Weitblick-Farben (`ink` Kontur, `pine` Körper, `pine-soft` Bauch, `horizon` Schnabel und Füße, `surface` Augen). Eulen sehen bekanntlich gut in die Ferne.

- `weitblick-eule-fokus.svg`: schaut nach unten auf den Bildschirm. Für die Fokusphase, Tray-Popover, Statistik.
- `weitblick-eule-weitblick.svg`: schaut zur Seite in die Ferne. Für die Erinnerung und das Pausen-Overlay.
- `weitblick-eule-blinzeln.svg`: Augen zu. Für "Pausiert", Ruhezeiten, leere Zustände.
- `weitblick-app-icon-1024.png`: App-Icon, Eule auf `sky` mit abgerundeten Ecken.
- `weitblick-eule-sprites.png`: Sprite Sheet mit allen 17 Einzelbildern der Animationen, je 20x20 px nebeneinander (20 statt 16 px, damit Platz für Hüpfer, Flügel und Funkeln ist).
- `weitblick-eule-animationen.json`: alle Animationen als Folge von Frame-Nummern und Dauer in ms, dazu die Auswahlregel mit Gewichten. Damit baust du sie in Flutter gestochen scharf nach.
- Fertige GIFs (240 px, transparent): `weitblick-eule-umschauen.gif`, `-huepfen.gif`, `-fluegel.gif`, `-zwinkern.gif`, `-ausschau.gif`, `-kopfdrehen.gif` (selten), `-geschafft.gif` (nach der Pause).

Auswahl: Bei jeder Pause zufällig gewichtet (Umschauen 24, Hüpfen, Flügel, Zwinkern, Ausschau je 19, Kopf drehen 2), nie zweimal hintereinander dieselbe Animation. Geschafft läuft nur nach einer abgeschlossenen Pause.

Regeln: nur in ganzzahligen Vielfachen skalieren (16, 32, 48, 64 px ...) und immer mit `image-rendering: pixelated`, sonst verschwimmen die Pixel. Die Kontur ist `ink`; auf dem dunklen Theme steht die Eule trotzdem gut, weil Körper und Bauch hell genug sind. Nicht umfärben, nicht drehen, keine Verläufe.
