# One Extra Stroke — Release Status

Updated: 2026-12-29 (Asia/Shanghai)

Series: Compile Errors · Volume II (first of twelve). Bundle `com.lixing.compileerrorsoneextrastroke`.

| Stage | Status | Evidence |
|---|---|---|
| Design + GDD | DONE | docs/GDD.md (v0.2) |
| Engine, levels, daily generator | DONE | scripts/engine.gd, data/levels.json, tools/gen_levels.py |
| Rules + 366-day daily tests | DONE | tests/test_rules.gd — 1,822 checks, 0 fails |
| UI smoke (60 tablets, chapters, daily, settings, layouts) | DONE | tests/smoke_ui.gd — 351 checks, 0 fails |
| Captures + store frames | DONE | shots/ 11 (360×640), shots_tall/ 11 (720×1560), shots_wide/ 11 (1024×1366); store/ 8 iPhone + 6 iPad; docs/contact_sheet.png, docs/store_preview.png |
| App icon | DONE | assets/icon.png 1024×1024 RGB via tools/make_icon.py; web/icon.png |
| iOS export preset | DONE | export_presets.cfg, bundle com.lixing.compileerrorsoneextrastroke, min iOS 16.0, project-only export |
| Pages (landing / privacy / support) | LOCAL PASS | index.html, privacy.html, support.html, web/ bundle; tools/check_pages.py PASS |
| GitHub repo + Pages | PENDING | planned https://github.com/lm203688/one-extra-stroke |
| GitHub CI (ci.yml) | PENDING | .github/workflows/ci.yml |
| Metadata + review notes draft | DONE | docs/APP_STORE_METADATA_DRAFT.md |
| Archive workflow (Xcode 27) | PENDING | followdeck-ios workflow oneextrastroke-ios-archive.yml |
| Bundle ID + ASC App record | PENDING | web-only app record creation |
| Build 1 upload + attach | PENDING | |
| Submit for App Review | PENDING | |
| App Store link | PENDING | https://apps.apple.com/app/id<APP_ID> after approval |
