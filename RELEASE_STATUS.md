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
| Archive workflow (Xcode 27) | DONE | followdeck-ios workflow oneextrastroke-ios-archive.yml, run 52419758116 all steps success |
| Bundle ID + ASC App record | DONE | bundle 98Z3Z3Z83U; App Apple ID 6853384619, listing name "One Extra Stroke" created via ASC web |
| Build 1 upload + attach | DONE | build 1 075c6112-0ee2-4ba7-a349-8807bbc79c4a VALID (min iOS 16.0, encrypt False), attached to version 1.0 and Internal group |
| Submit for App Review | SUBMITTED | submission 08098f37-0009-4965-af9d-9de8871df21e WAITING_FOR_REVIEW, submitted 2026-12-29T00:55:19.737Z; version 1.0 WAITING_FOR_REVIEW |
| Metadata / categories / age | DONE | GAMES + GAMES_PUZZLE + GAMES_BOARD, 4+, copyright 2026 Xing Li, subtitle "Clay tablet stroke puzzle" |
| Price | DONE | USD 2.99 schedule (price point 10036) |
| Screenshots | DONE | 8 iPhone (APP_IPHONE_67) + 6 iPad (APP_IPAD_PRO_3GEN_129), all COMPLETE |
| Privacy | PUBLISHED | Data Not Collected, published by Xing Li |
| Availability | DONE | 175 rows, 174 available, only CHN off |
| Review detail | DONE | id ed00b218-e6ac-4f8e-9649-78f1d3cb7e7f, notes 3446 chars |
| Review recording (Guideline 2.1) | ATTACHED | one-extra-stroke-1.0-review-recording.mp4 (720×1280, 20 fps, 69.7 s, H.264, no audio, black-free) via x11-demo run 52422908652; attachment add48d11-34fc-46ec-8647-0db5d169fa73 COMPLETE; notes section "8. Review recording" added |
| App Store link | LIVE (after approval) | https://apps.apple.com/app/id6853384619 |
