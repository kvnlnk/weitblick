# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

One Flutter codebase: tray app for Linux and Windows, app for Android and iOS. The Weitblick brand
language (tokens, owl, voice) is the same everywhere; each OS keeps its native conventions for the
tray/menu bar, windows, notifications and system settings (theme, reduced motion, text size).

## Users

People who spend many hours a day at a screen: office work, study, home office. They are in the
middle of focused work and do not want to be interrupted more than necessary. Many use the desktop
app in the evening, so the dark theme matters as much as the light one.

## Product Purpose

Weitblick reminds you of the 20-20-20 rule: every 20 minutes of screen time, look at something about
6 meters away for 20 seconds. Success means the user actually takes these short breaks, day after
day, without feeling nagged or guilty, and keeps the app running because it stays out of the way.

## Positioning

A quiet companion, not a coach. For 20 minutes the app is almost invisible (a small ring in the
tray); the break is a small card in the corner, never a full-screen block, and it never takes the
keyboard focus, so work continues. A pixel owl, which is far-sighted by nature, models the break
by looking into the distance.

## Operating Context

- Desktop: tray icon with an 8-step progress ring, popover from the tray, break card bottom right,
  settings window, welcome window on first launch. Linux runs under XWayland so the card can be
  placed and kept on top. Linux panels open the tray menu on click; its first entry opens the popover.
- After 5 minutes without input the user counts as away and the interval starts over. This also holds
  for passive watching in full screen: a video without input is idle time, not screen time.
- With input, full-screen apps delay a break by at most 10 minutes. X11 needs nothing extra; GNOME
  on Wayland needs the optional GNOME Shell extension, which shares only yes or no. Other Wayland
  desktops reveal only XWayland apps.
- Phone: reminder via notification, break screen, statistics.
- Screen time is measured per device (idle and lock detection on desktop, screen activity on phone).
- Desktop and phone each work completely on their own. Pairing PC and phone (shared screen time,
  reminder on the device in use) is optional and comes later (phase 2).

## Capabilities and Constraints

- The Linux AppImages need glibc 2.38 or newer on both architectures (x86_64, aarch64).
- Free and open source, distributed via GitHub releases (AppImage and the optional GNOME
  extension first, Windows installer and mobile packages later). The app has no update check.
- Offline and private: no analytics, no tracking, no own server. Without pairing, all data stays
  on the device; optional pairing only exchanges data between the user's own devices.
  Fonts are bundled, never loaded at runtime.
- English and German UI via ARB files. Follow system preferences by default, with English as
  the fallback. The welcome window and settings allow a manual override.
- Interval, break length, snooze, quiet hours, autostart and theme are user settings; the app
  follows the system theme by default.
- Phases: A Linux desktop (built, first stable release is 0.1.0), B Windows, C Android, D iOS,
  E optional pairing (see `TASKS.md`). B to E are plans, not features.

## Brand Commitments

- Name and claim: **Weitblick**, "20 Minuten Fokus. 20 Sekunden Horizont."
- Voice: short, friendly, German with "Du" and an English version in the same tone. No exclamation
  cascades, no guilt, no health pathos. Buttons start with a verb. Skipped breaks are "kein
  Problem".
- Two states carry the brand: focus (`pine`, calm, nearly invisible) and break (`horizon` amber,
  only while a break is due or running).
- The pixel owl (`design/mascot/`) is the face of the app: silent, no speech bubbles, no name in the
  UI; always pixel-exact with integer scaling, never recolored or rotated.
- Source of truth for visuals: `design/brand-book.md`, `design/screens.md`, `design/tokens.json`.

## Evidence on Hand

- Brand book, screen descriptions D1–D5 and mobile screens, design tokens: `design/`.
- Owl sprite sheet, animations JSON, static SVGs, GIFs and app icon: `design/mascot/`.
- Generated tray and app icons: `assets/icons/`.
- README pictures rendered from the real widgets: `assets/showcase/`.
- Tested on a real desktop: Ubuntu with GNOME on Wayland only. KDE Plasma and X11 sessions are not
  verified (status in `TASKS.md`).
- No users, testimonials, store listings or usage numbers exist yet; do not invent any.

## Product Principles

1. Stay out of the way: invisible during focus, never steal focus or block the screen.
2. The break must be unmistakable: amber appears only for the break, so it keeps its signal.
3. Encourage, never blame: every text works for someone who just skipped three breaks.
4. Each device stands alone: pairing is a bonus, never a requirement.
5. Private by default: nothing leaves the device unless the user pairs their own devices.

## Accessibility & Inclusion

- All text pairs reach at least 4.5:1 contrast in both themes; minimum text size 13 px.
- Focus and break differ in brightness, not only hue, for color-vision deficiencies.
- Respect "reduce motion": the owl shows a static frame instead of animating.
- Semantics labels for icon buttons and the owl; touch targets at least 44 px.
- Typefaces chosen for legibility (Atkinson Hyperlegible Next/Mono).
