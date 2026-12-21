# Design System — FocusGrid (Terminal Wayfinding)

## Visual World
- **System:** Terminal Wayfinding (Schiphol airport signage grammar — `wayfinding-cartography-signage-terminal-yellow-wayfinding`, `seed:fbb245939ab01311`).
- **Core Idea:** High-contrast spatial scanning under time pressure. Every decision surface behaves like an airport departure gate board: instant readability, monumental target numbers, zero decorative clutter.

## Color Tokens (`FocusGridPalette` via `ThemeExtension`)

### Light Mode (Day Terminal — Primary)
| Token | Hex | Role |
|---|---|---|
| `ground` | `#F5C400` | Signal yellow primary work field |
| `headerBg` | `#0B0B0B` | Sign-black top decision band |
| `headerInk` | `#FFFFFF` | Monumental target numeral & header title |
| `headerAccent` | `#F5C400` | Live stopwatch & `SZUKASZ` badge |
| `card` | `#FFFFFF` | Active board tiles & unselected size cards |
| `cardFound` | `#E0B200` | Found tiles receding into the yellow field |
| `border` | `#0B0B0B` | Crisp 2px architectural tile & strip rules |
| `ink` | `#0B0B0B` | Primary numerals and labels |
| `error` | `#D92D20` | Full-screen 1-second wrong-tap red blur |

### Dark Mode (Night Terminal — `ThemeMode.system`)
| Token | Hex | Role |
|---|---|---|
| `ground` | `#111111` | Matte black departure-board field |
| `headerBg` | `#F5C400` | Inverted yellow decision band |
| `headerInk` | `#0B0B0B` | Monumental target numeral |
| `card` | `#1E1E1E` | Active tiles with `#3E3E3E` 2px borders |
| `cardFound` | `#161616` | Muted found tiles (`#4A4A4A` ink) |
| `error` | `#EF4444` | Full-screen red blur lockout |

## Typography & Numerals
- Primary typeface: **Rubik** (weights 400, 500, 600, 700, 800 — bundled in `assets/fonts/` for offline Android/Web rendering + Google Fonts link in `web/index.html`), fallback `system-ui`, `sans-serif`.
- All numeric readouts (grid cells, target numeral, stopwatch, PB deltas) use `FontFeature.tabularFigures()` to prevent horizontal jitter.
- Heavy weights (`w800`–`w900`) carry hierarchy without decorative shadows; labels use tracked uppercase (`letterSpacing: 0.8–1.4`).

## Geometry, Motion & Accessibility
- **Sharp architectural radii:** `5–6px` on grid cells, `8px` on buttons/cards, `12px` on dialogs — `2px` solid borders replace soft drop shadows.
- **Signature components:** square inset pictograms (grid emblem, edge-locked start arrow), full-bleed contrasting top decision band, thumb-zone bottom control strip (`← MENU · PB · NOWA ↻`).
- **Accessibility:** `Semantics(button: true)` + `InkWell` ripple on every tile and size card; `Semantics(liveRegion: true)` on the 1s lockout overlay; all transitions honor `MediaQuery.disableAnimationsOf(context)`.
