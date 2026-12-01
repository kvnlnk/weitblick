# Mascot: the Weitblick owl

A 16x16 pixel owl in the Weitblick colors (`ink` outline, `pine` body, `pine-soft` belly, `horizon` beak and feet, `surface` eyes). Owls are famously good at seeing into the distance.

- `weitblick-eule-fokus.svg`: looks down at the screen. For the focus phase, tray popover, statistics.
- `weitblick-eule-weitblick.svg`: looks sideways into the distance. For the reminder and the break card.
- `weitblick-eule-blinzeln.svg`: eyes closed. For "paused", quiet hours, empty states.
- `weitblick-app-icon-1024.png`: app icon, owl on `sky` with rounded corners.
- `weitblick-eule-sprites.png`: sprite sheet with all 17 animation frames, 20x20 px each, side by side (20 instead of 16 px to leave room for hops, wings and sparkles).
- `weitblick-eule-animationen.json`: all animations as sequences of frame numbers with durations in ms, plus the selection rule with weights. Use it to rebuild them pixel-perfect in Flutter.
- Ready-made GIFs (240 px, transparent): `weitblick-eule-umschauen.gif`, `-huepfen.gif`, `-fluegel.gif`, `-zwinkern.gif`, `-ausschau.gif`, `-kopfdrehen.gif` (rare), `-geschafft.gif` (after the break).

Selection: weighted random on every break (umschauen 24; huepfen, fluegel, zwinkern, ausschau 19 each; kopfdrehen 2), never the same animation twice in a row. `geschafft` only plays after a completed break.

Rules: scale only by integer multiples (16, 32, 48, 64 px …) and always with `image-rendering: pixelated` (Flutter: `FilterQuality.none`), otherwise the pixels blur. The outline is `ink`; the owl still reads well on the dark theme because body and belly are light enough. Do not recolor, rotate or add gradients.

The animation and frame names (`umschauen`, `geschafft`, `fokus`, …) are identifiers used in code and stay as they are.
