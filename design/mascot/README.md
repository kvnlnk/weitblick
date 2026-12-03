# Mascot: the Weitblick owl

A 16x16 pixel owl in the Weitblick colors (`ink` outline, `pine` body, `pine-soft` belly, `horizon` beak and feet, `surface` eyes). Owls are famously good at seeing into the distance.

- `weitblick-owl-focus.svg`: looks down at the screen. For the focus phase, tray popover, statistics.
- `weitblick-owl-far.svg`: looks sideways into the distance. For the reminder and the break card.
- `weitblick-owl-blink.svg`: eyes closed. For "reminders off", quiet hours, empty states.
- `weitblick-app-icon-1024.png`: app icon, owl on `sky` with rounded corners.
- `weitblick-owl-sprites.png`: sprite sheet with all 17 animation frames, 20x20 px each, side by side (20 instead of 16 px to leave room for hops, wings and sparkles).
- `weitblick-owl-animations.json`: all animations as sequences of frame numbers with durations in ms, plus the selection rule with weights. Use it to rebuild them pixel-perfect in Flutter.
- Ready-made GIFs (240 px, transparent): `weitblick-owl-look-around.gif`, `-hop.gif`, `-flap.gif`, `-wink.gif`, `-lookout.gif`, `-head-turn.gif` (rare), `-celebrate.gif` (after the break).

Selection: weighted random on every break (lookAround 24; hop, flap, wink, lookout 19 each; headTurn 2), never the same animation twice in a row. `celebrate` only plays after a completed break.

Rules: scale only by integer multiples (static 16x16 SVGs: 16, 32, 48 … px; 20x20 sprite frames, which the app uses for every owl it draws: 20, 40, 80, 160 … px) and always with `image-rendering: pixelated` (Flutter: `FilterQuality.none`), otherwise the pixels blur. The outline is `ink`; the owl still reads well on the dark theme because body and belly are light enough. Do not recolor, rotate or add gradients.

The animation and frame names (`lookAround`, `celebrate`, `focus`, …) are code identifiers. Text shown to users never contains them; it comes from the ARB files.
