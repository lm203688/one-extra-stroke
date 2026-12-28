# Compile Errors: One Extra Stroke

A premium, offline, English-only clay-tablet stroke puzzle for iPhone and iPad, built with **Godot 4.8**.

One wedge on the tablet is wrong. Tap a wedge to remove or add exactly one stroke so every sign is a digit the scribes know and the line comes out true. Sixty tablets in six chapters, a fresh date-seeded daily tablet, no timer, no fail state, no ads, no IAP, no network.

## Run

```
godot --path .            # play
godot --headless --path . --script tests/test_rules.gd   # 1,822 rule + daily checks
godot --headless --path . --script tests/smoke_ui.gd     # 351 UI input-path checks
```

## Capture and store frames

```
# 360x640, 720x1560 and 1024x1366 raw captures (OES_SHOT_DATE pins the daily tablet for reproducible shots)
OES_SHOT_DIR=$PWD/shots OES_SHOT_TAG=std OES_SHOT_DATE=2026-12-28 xvfb-run -a -s "-screen 0 360x640x24" \
  godot --path . --resolution 360x640 --script scripts/capture_shots.gd
# same command with shots_tall / 720x1560 and shots_wide / 1024x1366
python3 tools/make_store_shots.py      # store/iphone-01..08.png (1320x2868), store/ipad-01..06.png (2064x2752)
python3 tools/make_contact_sheet.py    # docs/contact_sheet.png
```

## Release assets

```
python3 tools/make_icon.py           # assets/icon.png 1024x1024 RGB (also copied to web/icon.png)
python3 tools/check_pages.py         # validates index.html, privacy.html, support.html, web/ bundle, store frames, export preset
```

- App icon: `assets/icon.png` — fired-clay tablet with 4+4=8 cut as wedges, the last wedge still glowing ember.
- Pages: `index.html`, `privacy.html`, `support.html` + `web/` (font subset, icon, 8 gallery shots), published from `main` at https://lm203688.github.io/one-extra-stroke/
- iOS export preset: `export_presets.cfg` — bundle `com.lixing.compileerrorsoneextrastroke`, team 98KA35Y747, min iOS 16.0, project-only export into `build/ios`.
- CI: `.github/workflows/ci.yml` — Godot 4.8 import, main-scene boot, 1,822 rule checks, 351 UI checks, icon, 11 captures, store frames, contact sheet, Pages validation.
- Store metadata and the Guideline 2.1 review-note draft: `docs/APP_STORE_METADATA_DRAFT.md`; stage tracker: `RELEASE_STATUS.md`.

## Layout

- `scripts/engine.gd` — seven-segment glyph rules, expression parser, single-stroke solution finder, chapter metadata, deterministic daily-tablet generator
- `scripts/main.gd` — the only scene: custom-drawn screens (title, chapter list, tablet, settings), responsive 360×640 design column, tap hit-testing, save, synthesized click
- `data/levels.json` — 60 tablets; `tools/gen_levels.py` is the generator + uniqueness verifier
- `docs/GDD.md` — design document; `docs/contact_sheet.png` — 11-capture sheet; `docs/APP_STORE_METADATA_DRAFT.md` — store copy and review notes
- `shots/` — 360×640 captures; `shots_tall/` — 720×1560; `shots_wide/` — 1024×1366; `store/` — App Store frames; `web/` — Pages fonts, icon, gallery shots; `index.html` / `privacy.html` / `support.html` — GitHub Pages site

Save file: `user://one_extra_stroke_save.json` — solved tablets, per-date daily marks, sound setting, last tablet. No data leaves the device.

Based on the *Compile Errors* series (Vol. I: *The Second Grain of Sand*). Original code, art and audio; no third-party assets.