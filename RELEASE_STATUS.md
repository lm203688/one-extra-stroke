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
| Pages (landing / privacy / support) | LIVE | https://lm203688.github.io/one-extra-stroke/ — landing, privacy.html, support.html all 200 (Pages build 20:29:33Z) |
| GitHub repo + Pages | DONE | https://github.com/lm203688/one-extra-stroke (public, main 10f4d2a), Pages from main / |
| GitHub CI (ci.yml) | GREEN | run 52379230451 on 10f4d2a, all 15 steps success; artifact oneextrastroke-shots 4.6 MB |
| Metadata + review notes draft | DONE | docs/APP_STORE_METADATA_DRAFT.md |
| Archive workflow (Xcode 27) | PENDING | followdeck-ios workflow oneextrastroke-ios-archive.yml |
| Bundle ID + ASC App record | PENDING | web-only app record creation |
| Build 1 upload + attach | PENDING | |
| Submit for App Review | PENDING | |
| App Store link | PENDING | https://apps.apple.com/app/id<APP_ID> after approval |
