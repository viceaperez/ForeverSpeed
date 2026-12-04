# Changelog

## 1.2.1
- Battlegrounds and other places where the game hides speeds from addons:
  - The Titan bar says why, e.g. "hidden (PvP)", instead of a row of dashes.
  - The floating box and the hover tooltips still show the hidden speeds, in yd/s. The game blocks the math needed for % and Diff there.
- The position-based fallback for your own speed no longer runs where the game blocks positions (dungeons, battlegrounds).
- The minimap button uses its own tooltip, so it can't interfere with unit tooltips in instances.
- Safer handling of hidden values: no Lua errors if the game hides the target, positions or zone IDs.
- New `/fspeed debug`: once a second, prints where each speed comes from, what the game is hiding, and whether the Titan text fits its button.

## 1.2.0
- Code reorganized into small modules. Nothing changes for players.
- Fix: negative differences were rounded one point too far (−40% showed as −41%).

## 1.1.1
- Display scale is now a slider (0.5x to 3.0x).

## 1.1.0
- Minimap button: left-click opens settings, right-click toggles the display, drag to move it.
- Settings window, opened with `/fspeed`, the minimap button, Alt-click on Titan, or Options → AddOns.
- Options to hide the floating display and the minimap button.
- Titan Panel bar options: choose which values to show, labels, colors, and units.

## 1.0.0
- First release: your speed, your target's speed and the difference, in a floating box and as a Titan Panel / LibDataBroker plugin.
