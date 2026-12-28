# Compile Errors: One Extra Stroke — Game Design Document (M2)

Version: 0.2 · 2026-12-28 · Godot 4.8 · iPhone / iPad portrait · English only
Series: Compile Errors (Volume II), adapted from v01 *The Second Grain of Sand*

## 1. One-line pitch

A scribe's apprentice left one extra stroke on a clay tablet — you tap a single wedge to remove or add exactly one stroke so the line becomes true again.

## 2. Hook (30 seconds)

A tablet reads `4 + 4 = 9`. The grooves of every wedge are visible; tap a wedge and the sign changes. One tap turns the 9 into an 8 and the tablet seals green: **THE TABLET IS TRUE.**

## 3. Core rule

- Every digit is drawn as a seven-segment "wedge sign" (the 0–9 shapes of a matchstick puzzle).
- A tablet is a valid equation built from digits, `+`, `-`, `*` and one `=`.
- On each tablet **one stroke is wrong**. Tapping any wedge toggles it (adds it if absent, removes it if present).
- The tablet is solved when every sign maps to a digit 0–9 and both sides of the equation evaluate equal.
- No timer, no fail state, no lives. RESET restores the tablet; HINT glows the glyph that holds the error (not the stroke).

## 4. Content

| Chapter | Tag | Rule family | Tablets |
|---|---|---|---:|
| I · The Apprentice's Tablet | add1 | one-digit addition | 10 |
| II · The Gatekeeper's Tally | sub1 | one-digit subtraction | 10 |
| III · The Courthouse Ledger | add2 | two-digit addition | 10 |
| IV · The Quartermaster's Debt | sub2 | two-digit subtraction | 10 |
| V · The Stone Room | mix | three-term mixed + and - | 10 |
| VI · The Clay Market | mul | one-digit multiplication with two-digit products | 10 |

Every level is machine-verified by `tools/gen_levels.py`: the start tablet is false and fully legible, and there is **exactly one** single-stroke toggle in the entire tablet that makes it true. The same invariants are re-checked in `tests/test_rules.gd`.

## 5. Depth layers (M2)

- **In-run**: locate the wrong stroke among 4–11 glyphs; later chapters lengthen the line and add offsets.
- **Chapter select**: the title's CHAPTERS button opens six chapter cards. Each card shows its numeral, name, rule family, solved count and a progress bar; a completed chapter is outlined in the true-tablet sigil green. Tapping a card opens that chapter's first unsolved tablet (or its first tablet once all ten are true). BACK from a campaign tablet returns to the chapter list.
- **Daily tablet**: the title's DAILY button opens a date-seeded tablet — one per calendar day, the same tablet on every device. The generator picks one of four true-equation families (two-digit addition, two-digit subtraction, one-digit multiplication, three-term mixed), then flips one stroke on one digit to another valid sign and keeps the result only if it is false and has exactly one single-stroke solution that restores the original line. The seed is an FNV-1a hash of `YYYY-MM-DD` driving Godot's PCG32 RNG; the date, equation and stroke are therefore fully deterministic and offline. A solved daily tablet gets a green mark on the title button and a sigil outline, and is stored per date. The DONE button returns to the title.
- **Settings**: SOUND EFFECTS toggles the synthesized click/chime (saved); RESET PROGRESS requires a second confirming tap within four seconds and clears every solved tablet and daily mark while keeping settings. The screen also states the privacy posture: offline, no ads, no IAP, no tracking, no data collected.
- **Meta**: 60 tablets, save of every true tablet, "continue" resumes at the first unsolved tablet; daily marks accumulate in the same save file.
- **Mastery**: with only one legal toggle, mastery is recognition speed and system thinking (which glyph *could* become another valid digit? — the one-stroke adjacency graph 0↔8, 1↔7, 3↔9, 5↔6, 5↔9, 6↔8, 8↔9).

## 6. Visual & audio

Warm clay tablet on ink-brown backdrop; wedges are thick rounded ink strokes with a lighter bevel, empty groove underlays hint at what can be added. Ember orange for actions, pale green sigil for true. Audio is synthesized on device (no samples): a 660 Hz chime for true, 190 Hz thud for false, 35 ms pulse; silent when SOUND EFFECTS is OFF.

## 7. Accessibility & layout

All target meanings are shape + text based (never colour only); the status line spells every state out in words; results are not timed; touch targets on the chapter cards, tabs and settings rows are at least 44 pt tall.

The 360×640 design column is centred on the device canvas: `window/stretch/aspect = expand` widens the logical viewport on iPad (4:3 → 480×640) and lengthens it on tall phones (19.5:9 → 360×780). Background strata and the ember glow extend into the side margins, pointer input is translated by the same offset, and the whole interface is reachable at every tested size.

## 8. Compliance posture

- Fully offline, no accounts, no analytics, no ads, no IAP. App Privacy: no data collected.
- All text is English; no third-party art, fonts or audio in the app; all content original. (The store frames are composed offline with the system Lato font and are not shipped in the binary.)
- No violence, no real persons, no trademarks; the historical setting is narrative flavour only.
- Supply: all regions except mainland China.

## 9. M2 verification

- `tests/test_rules.gd` — 1,822 checks, 0 fails: 60 tablets (start false, one solution, one-stroke delta, chapter composition) + chapter metadata + a full 366-day sweep of the daily generator (valid false start, unique solution restoring `final`, true `final`, metadata, no fallback, ≥300 distinct tablets, all four families, determinism, no repeat on consecutive days).
- `tests/smoke_ui.gd` — 351 checks, 0 fails: all 60 tablets solved through real pointer taps; chapter list (six cards, counts, card taps, first-unsolved resume, back chain); daily flow (entry, board, uniqueness, wrong stroke, reset, solve, per-date mark, DONE, determinism, back); settings (sound on/off suppresses audio nodes, two-tap erase, save file contents, settings survive erase); wide (480×640) and tall (360×780) offset hit-mapping.
- Captures: `shots/` 11 PNG at 360×640, `shots_tall/` 11 at 720×1560, `shots_wide/` 11 at 1024×1366, `docs/contact_sheet.png`.
- Store frames (`tools/make_store_shots.py`): `store/iphone-01..08.png` at 1320×2868 and `store/ipad-01..06.png` at 2064×2752.

## 10. Publishing checklist

- [x] Rules engine + 60 levels with unique solutions verified (rules suite)
- [x] UI smoke over all 60 tablets through the real input path, plus M2 flows
- [x] M2: daily seeded tablet, chapter select screen, settings, iPad / tall-phone layout and frames
- [x] Three capture tiers, 8 iPhone and 6 iPad store frames, contact sheet
- [x] App icon (`assets/icon.png` via `tools/make_icon.py`), iOS export preset (`export_presets.cfg`), GitHub Pages (landing / privacy / support), store metadata + 2.1 review-note draft
- [x] GitHub repository `lm203688/one-extra-stroke`, Pages live, CI workflow `.github/workflows/ci.yml` green on run 52379230451
- [ ] App Store Connect record, metadata, screenshots, build 1, review submission with 2.1 notes and a review recording
