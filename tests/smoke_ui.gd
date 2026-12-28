extends SceneTree
## UI smoke for One Extra Stroke (M2): drives every tablet through the real input path,
## then walks chapters, the daily tablet, settings and wide-canvas hit mapping.

const E = preload("res://scripts/engine.gd")
const LEVELS := "res://data/levels.json"

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _run() -> void:
	var fails := 0
	var checks := 0
	var scene: PackedScene = load("res://scenes/Main.tscn")
	var main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	# pin the control to the 360x640 design column; headless windows report a 640x640 canvas
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(360, 640)
	await _frames(1)
	checks += 1
	if main.screen != "title":
		print("FAIL initial screen ", main.screen); fails += 1

	# clear any save left by an earlier run so counts start from zero
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": true}, "current": 0}
	main._go_title()
	await _frames(1)

	# tap BEGIN
	main._pointer_down(Vector2(180, 470))
	await _frames(2)
	checks += 1
	if main.screen != "game" or main.is_daily:
		print("FAIL begin tap ", main.screen); fails += 1

	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string(LEVELS))
	for i in range(levels.size()):
		main._start_at(i)
		await _frames(1)
		var sol: Dictionary = E.solutions(main.tokens)[0]
		# hit-test the solution segment by tapping its midpoint
		var hit_ok := false
		for g in main.glyph_layout:
			if g["kind"] == "digit" and int(g["index"]) == int(sol["index"]):
				var seg: Array = g["segs"][int(sol["bit"])]
				var mid: Vector2 = (seg[0] + seg[1]) * 0.5
				var hit: Dictionary = main._segment_at(mid)
				hit_ok = not hit.is_empty() and int(hit["index"]) == int(sol["index"]) and int(hit["bit"]) == int(sol["bit"])
		checks += 1
		if not hit_ok:
			print("FAIL hit test level ", i); fails += 1
		# a wrong stroke must not solve it
		var wrong_bit := (int(sol["bit"]) + 1) % 7
		main._apply_toggle(int(sol["index"]), wrong_bit)
		checks += 1
		if main.solved_now:
			print("FAIL wrong stroke solved level ", i); fails += 1
		main._on_button("reset")
		checks += 1
		if main.toggles_used != 0:
			print("FAIL reset level ", i); fails += 1
		# real tap on the solution segment
		for g in main.glyph_layout:
			if g["kind"] == "digit" and int(g["index"]) == int(sol["index"]):
				var seg2: Array = g["segs"][int(sol["bit"])]
				main._pointer_down((seg2[0] + seg2[1]) * 0.5)
		checks += 1
		if not main.solved_now:
			print("FAIL solve level ", i, " ", levels[i]["start"]); fails += 1
		checks += 1
		if not main.progress["solved"].has(str(i)):
			print("FAIL progress level ", i); fails += 1

	# solved -> NEXT button advances
	main._start_at(0)
	main._apply_toggle(int(E.solutions(main.tokens)[0]["index"]), int(E.solutions(main.tokens)[0]["bit"]))
	main._pointer_down(Vector2(180, 478))
	await _frames(1)
	checks += 1
	if main.level_index != 1:
		print("FAIL next button ", main.level_index); fails += 1

	# hint button
	main._start_at(0)
	main._pointer_down(Vector2(252, 475))
	await _frames(1)
	checks += 1
	if main.msg == "" or main.hint_until != 1:
		print("FAIL hint button"); fails += 1

	# back button from a campaign tablet opens the chapter list
	main._pointer_down(Vector2(40, 30))
	await _frames(1)
	checks += 1
	if main.screen != "chapters":
		print("FAIL back to chapters ", main.screen); fails += 1

	# chapter list: six cards, all 60 solved -> every chapter shows complete
	checks += 1
	if main._buttons_now().size() != 7:
		print("FAIL chapters button count ", main._buttons_now().size()); fails += 1
	for ci in range(6):
		checks += 1
		if main._chapter_solved(ci) != 10:
			print("FAIL chapter solved count ", ci, main._chapter_solved(ci)); fails += 1
		checks += 1
		if main._buttons_now().has("chapter:%d" % ci) == false:
			print("FAIL chapter button missing ", ci); fails += 1
	# tap chapter VI card
	var r6: Rect2 = main._chapter_rect(5)
	main._pointer_down(r6.position + r6.size * 0.5)
	await _frames(1)
	checks += 1
	if main.screen != "game" or str(levels[main.level_index]["tag"]) != "mul" or main.level_index != 50:
		print("FAIL chapter VI tap ", main.screen, " ", main.level_index); fails += 1
	checks += 1
	if main.is_daily:
		print("FAIL chapter launched daily"); fails += 1

	# erase chapter V progress partially -> tapping V opens its first unsolved tablet
	for i in range(40, 60):
		if i < 44:
			main.progress["solved"].erase(str(i))
	main._go_chapters()
	await _frames(1)
	var r5: Rect2 = main._chapter_rect(4)
	main._pointer_down(r5.position + r5.size * 0.5)
	await _frames(1)
	checks += 1
	if main.level_index != 40 or main.screen != "game":
		print("FAIL chapter V first unsolved ", main.level_index); fails += 1

	# back -> chapters -> back -> title
	main._pointer_down(Vector2(40, 30))
	await _frames(1)
	checks += 1
	if main.screen != "chapters":
		print("FAIL game back to chapters ", main.screen); fails += 1
	main._pointer_down(Vector2(40, 30))
	await _frames(1)
	checks += 1
	if main.screen != "title":
		print("FAIL chapters back to title ", main.screen); fails += 1

	# daily tablet from the title button
	main.today_override = "2026-12-28"
	main._go_title()
	await _frames(1)
	main._pointer_down(Vector2(180, 536))
	await _frames(1)
	checks += 1
	if main.screen != "game" or not main.is_daily or main.daily_date != "2026-12-28":
		print("FAIL daily entry ", main.screen, " ", main.is_daily, " ", main.daily_date); fails += 1
	var exp_daily: Dictionary = E.daily_puzzle("2026-12-28")
	checks += 1
	if E.board_string(main.tokens) != str(exp_daily["start"]):
		print("FAIL daily board ", E.board_string(main.tokens), " vs ", exp_daily["start"]); fails += 1
	checks += 1
	var dsols: Array = E.solutions(main.tokens)
	if dsols.size() != 1 or dsols[0]["board"] != exp_daily["final"]:
		print("FAIL daily solutions in UI"); fails += 1
	# wrong tap keeps it unsolved
	var dsol: Dictionary = dsols[0]
	main._apply_toggle(int(dsol["index"]), (int(dsol["bit"]) + 1) % 7)
	checks += 1
	if main.solved_now:
		print("FAIL daily solved by wrong stroke"); fails += 1
	main._pointer_down(Vector2(100, 470))
	await _frames(1)
	checks += 1
	if main.toggles_used != 0 or E.board_string(main.tokens) != str(exp_daily["start"]):
		print("FAIL daily reset"); fails += 1
	# real tap on the right stroke
	for g in main.glyph_layout:
		if g["kind"] == "digit" and int(g["index"]) == int(dsol["index"]):
			var seg: Array = g["segs"][int(dsol["bit"])]
			main._pointer_down((seg[0] + seg[1]) * 0.5)
	await _frames(1)
	checks += 1
	if not main.solved_now:
		print("FAIL daily solve"); fails += 1
	checks += 1
	if not main.progress["daily"].has("2026-12-28"):
		print("FAIL daily progress mark"); fails += 1
	checks += 1
	if main.progress["solved"].size() != 56:
		print("FAIL daily solve touched campaign progress ", main.progress["solved"].size()); fails += 1
	# DONE returns to title; title now shows the daily mark for that date
	main._pointer_down(Vector2(180, 478))
	await _frames(1)
	checks += 1
	if main.screen != "title":
		print("FAIL daily done button ", main.screen); fails += 1
	# same date gives the same tablet again
	main._pointer_down(Vector2(180, 536))
	await _frames(1)
	checks += 1
	if E.board_string(main.tokens) != str(exp_daily["start"]):
		print("FAIL daily repeat determinism"); fails += 1
	# back from daily goes straight to title
	main._pointer_down(Vector2(40, 30))
	await _frames(1)
	checks += 1
	if main.screen != "title":
		print("FAIL daily back ", main.screen); fails += 1

	# settings: sound toggle
	main._pointer_down(Vector2(278, 536))
	await _frames(1)
	checks += 1
	if main.screen != "settings":
		print("FAIL open settings ", main.screen); fails += 1
	checks += 1
	if main._buttons_now().size() != 3:
		print("FAIL settings buttons ", main._buttons_now().size()); fails += 1
	var before_children: int = main.get_child_count()
	main._play_click(false)
	checks += 1
	if main.get_child_count() != before_children + 1:
		print("FAIL sound on should create a player"); fails += 1
	main._pointer_down(Vector2(180, 174))
	await _frames(1)
	checks += 1
	if main._sound_on():
		print("FAIL sound toggle off"); fails += 1
	before_children = main.get_child_count()
	main._play_click(false)
	main._play_click(true)
	checks += 1
	if main.get_child_count() != before_children:
		print("FAIL sound off must stay silent"); fails += 1
	main._pointer_down(Vector2(180, 174))
	await _frames(1)
	checks += 1
	if not main._sound_on():
		print("FAIL sound toggle on"); fails += 1

	# settings: erase needs a second confirming tap
	main._pointer_down(Vector2(180, 246))
	await _frames(1)
	checks += 1
	if main.reset_armed_t <= 0.0 or main.progress["solved"].size() == 0:
		print("FAIL erase arm should not erase yet"); fails += 1
	main._pointer_down(Vector2(180, 246))
	await _frames(1)
	checks += 1
	if main.progress["solved"].size() != 0 or main.progress["daily"].size() != 0 or main.reset_armed_t > 0.0:
		print("FAIL erase confirm ", main.progress["solved"].size(), " ", main.progress["daily"].size()); fails += 1
	checks += 1
	if main.msg != "PROGRESS ERASED.":
		print("FAIL erase message ", main.msg); fails += 1
	checks += 1
	if not main._sound_on():
		print("FAIL erase must keep settings"); fails += 1
	# the save on disk reflects the erase
	var saved = JSON.parse_string(FileAccess.get_file_as_string("user://one_extra_stroke_save.json"))
	checks += 1
	if typeof(saved) != TYPE_DICTIONARY or typeof(saved.get("solved")) != TYPE_DICTIONARY or saved["solved"].size() != 0 or saved["settings"]["sound"] != true:
		print("FAIL erase save state ", saved); fails += 1
	# back to title
	main._pointer_down(Vector2(40, 30))
	await _frames(1)
	checks += 1
	if main.screen != "title":
		print("FAIL settings back ", main.screen); fails += 1
	# after an erase, BEGIN opens tablet 1 again
	main._pointer_down(Vector2(180, 470))
	await _frames(1)
	checks += 1
	if main.screen != "game" or main.is_daily or main.level_index != 0:
		print("FAIL begin after erase ", main.level_index); fails += 1

	# wide canvas (iPad 4:3 -> 480x640 logical): the design column is centred
	main.size = Vector2(480, 640)
	checks += 1
	if main._offsets() != Vector2(60, 0):
		print("FAIL wide offset ", main._offsets()); fails += 1
	main._go_title()
	main._pointer_down(Vector2(60 + 180, 470))
	await _frames(1)
	checks += 1
	if main.screen != "game":
		print("FAIL wide tap did not hit begin ", main.screen); fails += 1
	# tall canvas (19.5:9 -> 360x780 logical): the design column is centred vertically
	main.size = Vector2(360, 780)
	checks += 1
	if main._offsets() != Vector2(0, 70):
		print("FAIL tall offset ", main._offsets()); fails += 1
	main._go_title()
	main._pointer_down(Vector2(180, 70 + 536))
	await _frames(1)
	checks += 1
	if main.screen != "game" or not main.is_daily:
		print("FAIL tall tap did not hit daily ", main.screen); fails += 1
	main.size = Vector2(360, 640)
	main._go_title()
	await _frames(1)

	print("UI SMOKE checks: ", checks, " fails: ", fails)
	print("UI SMOKE PASSED" if fails == 0 else "UI SMOKE FAILED")
	quit(0 if fails == 0 else 1)
