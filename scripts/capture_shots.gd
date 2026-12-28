extends SceneTree
## Deterministic screenshot driver for One Extra Stroke (M2).
## Run under Xvfb at any window size, e.g.
##   OES_SHOT_DIR=shots godot --path . --resolution 360x640 --script scripts/capture_shots.gd
## The layout centres the 360x640 design column on wider or taller canvases.

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""

func _initialize() -> void:
	out_dir = OS.get_environment("OES_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("OES_SHOT_TAG")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _shot(name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", name, " ", img.get_width(), "x", img.get_height(), " err=", err)

func _solve_current() -> void:
	var sol: Dictionary = E.solutions(main.tokens)[0]
	main._apply_toggle(int(sol["index"]), int(sol["bit"]))
	main.pulse_t = 0.0

func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = OS.get_environment("OES_SHOT_DATE")
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": true}, "current": 0}
	main._go_title()
	await _frames(2)
	await _shot("01_title.png")

	# tablet 1 in play
	main._start_at(0)
	await _frames(2)
	await _shot("02_tablet_01.png")

	# hint glow on tablet 1
	main._on_button("hint")
	await _frames(2)
	await _shot("03_hint.png")
	main._on_button("reset")

	# solved tablet 1
	_solve_current()
	await _frames(2)
	await _shot("04_tablet_true.png")

	# chapter III example (two-digit addition, index 20)
	main._start_at(20)
	await _frames(2)
	await _shot("05_chapter_iii.png")

	# chapter VI multiplication (index 55)
	main._start_at(55)
	await _frames(2)
	await _shot("06_chapter_vi.png")

	# wrong glyph feedback (level 3 toggle that makes an unknown sign)
	main._start_at(2)
	main._apply_toggle(0, 1)
	await _frames(2)
	await _shot("07_invalid.png")

	# chapter list with a believable mid-game progress: I done, II 6/10, III 7/10, IV 3/10, VI 1/10
	var marks := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 20, 21, 22, 23, 24, 25, 26, 30, 31, 32, 50]
	main.progress["solved"] = {}
	for i in marks:
		main.progress["solved"][str(i)] = true
	main._go_chapters()
	await _frames(2)
	await _shot("08_chapters.png")

	# daily tablet (date from OES_SHOT_DATE, else the device date)
	main._start_daily()
	await _frames(2)
	await _shot("09_daily.png")
	_solve_current()
	await _frames(2)
	await _shot("10_daily_true.png")

	# settings
	main._go_settings()
	await _frames(2)
	await _shot("11_settings.png")

	# leave no demo progress behind
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": true}, "current": 0}
	main._write_save()
	print("CAPTURE DONE ", tag)
	quit(0)
