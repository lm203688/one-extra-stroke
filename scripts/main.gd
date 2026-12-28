extends Control
## One Extra Stroke — a clay-tablet stroke puzzle.
## One wedge on the tablet is wrong. Tap a wedge to remove or add exactly one stroke.
## Screens: title · chapters · game (campaign or daily tablet) · settings.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://one_extra_stroke_save.json"

const W := 360.0
const H := 640.0
const BG := Color("17120e")
const BG2 := Color("211812")
const CLAY := Color("c9975f")
const CLAY_DARK := Color("a97a48")
const CLAY_HI := Color("e0b27c")
const INK := Color("2a1a10")
const INK_SOFT := Color("5b3d25")
const GROOVE := Color(0.16, 0.10, 0.06, 0.13)
const CREAM := Color("f0e2c8")
const EMBER := Color("e0893a")
const SIGIL := Color("7fb08a")
const WARN := Color("b5533c")
const PANEL := Color("241a13")

# Seven-segment geometry in unit glyph space (x: 0..1, y: 0..1).
const SEG_A := [Vector2(0.20, 0.07), Vector2(0.80, 0.07)]
const SEG_B := [Vector2(0.86, 0.14), Vector2(0.86, 0.45)]
const SEG_C := [Vector2(0.86, 0.55), Vector2(0.86, 0.86)]
const SEG_D := [Vector2(0.20, 0.93), Vector2(0.80, 0.93)]
const SEG_E := [Vector2(0.14, 0.55), Vector2(0.14, 0.86)]
const SEG_F := [Vector2(0.14, 0.14), Vector2(0.14, 0.45)]
const SEG_G := [Vector2(0.20, 0.50), Vector2(0.80, 0.50)]
const SEG_GEO := [SEG_A, SEG_B, SEG_C, SEG_D, SEG_E, SEG_F, SEG_G]

var levels: Array = []
var level_index := 0
var tokens: Array = []
var start_tokens: Array = []
var solved_now := false
var solved_any := false
var msg := ""
var toggles_used := 0
var hint_until := 0
var screen := "title"
var progress: Dictionary = {}
var glyph_layout: Array = []
var buttons: Array = []
var hover_seg := -1
var pulse_i := -1
var pulse_bit := -1
var pulse_t := 0.0
var shake_t := 0.0
var is_daily := false
var daily_date := ""
var daily: Dictionary = {}
var reset_armed_t := 0.0
var today_override := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_levels()
	_load_save()
	resized.connect(_update_queue)
	set_process(true)
	_go_title()


func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_ARRAY:
		levels = parsed


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	if typeof(progress.get("solved")) != TYPE_DICTIONARY:
		progress["solved"] = {}
	if typeof(progress.get("daily")) != TYPE_DICTIONARY:
		progress["daily"] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	if typeof(st.get("sound")) != TYPE_BOOL:
		st["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


# ------------------------------------------------------------------ navigation

func _go_title() -> void:
	screen = "title"
	msg = ""
	solved_now = false
	reset_armed_t = 0.0
	_update_queue()


func _go_chapters() -> void:
	screen = "chapters"
	msg = ""
	solved_now = false
	_update_queue()


func _go_settings() -> void:
	screen = "settings"
	msg = ""
	solved_now = false
	reset_armed_t = 0.0
	_update_queue()


func _start_at(idx: int) -> void:
	if levels.is_empty():
		return
	is_daily = false
	level_index = clampi(idx, 0, levels.size() - 1)
	progress["current"] = level_index
	_write_save()
	_load_level()
	screen = "game"


func _start_daily() -> void:
	daily_date = _today()
	daily = E.daily_puzzle(daily_date)
	is_daily = true
	_load_level()
	screen = "game"


func _load_level() -> void:
	var start_str := ""
	if is_daily:
		start_str = str(daily["start"])
	else:
		start_str = str(levels[level_index]["start"])
	start_tokens = E.parse(start_str)
	tokens = []
	for t in start_tokens:
		tokens.append(t.duplicate())
	solved_now = false
	solved_any = false
	msg = ""
	toggles_used = 0
	hint_until = 0
	pulse_i = -1
	pulse_bit = -1
	shake_t = 0.0
	_layout_equation()
	_update_queue()


func _layout_equation() -> void:
	glyph_layout = []
	if tokens.is_empty():
		return
	var max_w := 292.0
	var natural := 0.0
	for t in tokens:
		if t["kind"] == "digit":
			natural += 36.0
		else:
			natural += 30.0
	var unit := natural
	var scale := 1.0
	if natural > max_w:
		scale = max_w / unit
	var gw := 36.0 * scale
	var gh := 56.0 * scale
	var ow := 30.0 * scale
	var total := 0.0
	for t in tokens:
		total += gw if t["kind"] == "digit" else ow
	var x := (W - total) * 0.5
	var y := 236.0 - gh * 0.5
	var i := 0
	for t in tokens:
		if t["kind"] == "digit":
			var segs: Array = []
			for b in range(7):
				var g: Array = SEG_GEO[b]
				var p1 := Vector2(x + g[0].x * gw, y + g[0].y * gh)
				var p2 := Vector2(x + g[1].x * gw, y + g[1].y * gh)
				segs.append([p1, p2])
			glyph_layout.append({"index": i, "kind": "digit", "rect": Rect2(x, y, gw, gh), "segs": segs, "scale": scale})
			x += gw
		else:
			glyph_layout.append({"index": i, "kind": "op", "rect": Rect2(x, y, ow, gh), "scale": scale})
			x += ow
		i += 1


func _update_queue() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	if pulse_t > 0.0:
		pulse_t = maxf(0.0, pulse_t - delta)
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - delta)
	if pulse_t > 0.0 or shake_t > 0.0:
		queue_redraw()
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
		if reset_armed_t == 0.0 and screen == "settings":
			queue_redraw()


# ---------------------------------------------------------------- interactions

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	pos -= _offsets()
	var bs := _buttons_now()
	for id in bs:
		if _hit_rect(pos, bs[id]):
			_on_button(str(id))
			return
	if screen != "game" or solved_now:
		return
	var hit := _segment_at(pos)
	if not hit.is_empty():
		_apply_toggle(int(hit["index"]), int(hit["bit"]))


func _hit_rect(pos: Vector2, r: Rect2) -> bool:
	return r.has_point(pos)


func _point_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := 0.0
	var denom := ab.length_squared()
	if denom > 0.001:
		t = clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	var proj := a + ab * t
	return p.distance_to(proj)


func _segment_at(pos: Vector2) -> Dictionary:
	var best := 999.0
	var best_i := -1
	var best_b := -1
	for g in glyph_layout:
		if g["kind"] != "digit":
			continue
		var segs: Array = g["segs"]
		for b in range(7):
			var seg: Array = segs[b]
			var d: float = _point_to_segment(pos, seg[0], seg[1])
			if d < best:
				best = d
				best_i = int(g["index"])
				best_b = b
	if best_i >= 0 and best <= 15.0:
		return {"index": best_i, "bit": best_b}
	return {}


func _apply_toggle(idx: int, bit: int) -> void:
	tokens = E.toggle(tokens, idx, bit)
	toggles_used += 1
	pulse_i = idx
	pulse_bit = bit
	pulse_t = 0.35
	var ok := E.is_true(tokens)
	if ok:
		solved_now = true
		solved_any = true
		msg = "THE TABLET IS TRUE."
		if is_daily:
			progress["daily"][daily_date] = true
		else:
			progress["solved"][str(level_index)] = true
		_write_save()
		_play_click(true)
	elif not E.digits_valid(tokens):
		msg = "That is not a sign the scribes know."
		shake_t = 0.25
		_play_click(false)
	else:
		msg = "Still false. One stroke is all it takes."
		_play_click(false)
	_update_queue()


func _on_button(id: String) -> void:
	match id:
		"begin":
			_start_at(_first_unsolved())
		"chapters":
			_go_chapters()
		"daily":
			_start_daily()
		"settings":
			_go_settings()
		"back":
			if screen == "game":
				if is_daily:
					_go_title()
				else:
					_go_chapters()
			else:
				_go_title()
		"reset":
			_load_level()
		"hint":
			if not solved_now:
				var sols: Array = E.solutions(start_tokens)
				if sols.size() > 0:
					var s: Dictionary = sols[0]
					# hint = flash the glyph that holds the error (not the exact stroke)
					pulse_i = int(s["index"])
					pulse_bit = -1
					pulse_t = 1.2
					hint_until = 1
					msg = "Look closely at the glowing sign."
					_update_queue()
		"next":
			if is_daily:
				_go_title()
			elif level_index + 1 < levels.size():
				_start_at(level_index + 1)
			else:
				_go_chapters()
		"sound":
			var st: Dictionary = progress["settings"]
			st["sound"] = not bool(st.get("sound", true))
			_write_save()
			_update_queue()
		"erase":
			_tap_erase()
		_:
			if id.begins_with("chapter:"):
				var ci := int(id.substr(8))
				_start_at(_first_unsolved_in_chapter(ci))


func _tap_erase() -> void:
	if reset_armed_t > 0.0:
		progress["solved"] = {}
		progress["daily"] = {}
		progress["current"] = 0
		reset_armed_t = 0.0
		msg = "PROGRESS ERASED."
		_write_save()
	else:
		reset_armed_t = 4.0
		msg = ""
	_update_queue()


func _play_click(good: bool) -> void:
	if not _sound_on():
		return
	# Tiny synthesized feedback; harmless if audio device is headless.
	var p := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.08
	p.stream = gen
	add_child(p)
	p.play()
	var pb := p.get_stream_playback()
	if pb is AudioStreamGeneratorPlayback:
		var freq := 660.0 if good else 190.0
		for i in range(int(22050 * 0.05)):
			var v := sin(TAU * freq * float(i) / 22050.0) * (0.18 if good else 0.10)
			pb.push_frame(Vector2(v, v))
	get_tree().create_timer(0.2).timeout.connect(p.queue_free)


func _first_unsolved() -> int:
	for i in range(levels.size()):
		if not progress["solved"].has(str(i)):
			return i
	return 0


func _chapter_levels(ci: int) -> Array:
	var out: Array = []
	if ci < 0 or ci >= E.CHAPTERS.size():
		return out
	var tag: String = str(E.CHAPTERS[ci]["tag"])
	for i in range(levels.size()):
		if str(levels[i].get("tag", "")) == tag:
			out.append(i)
	return out


func _chapter_solved(ci: int) -> int:
	var n := 0
	for i in _chapter_levels(ci):
		if progress["solved"].has(str(i)):
			n += 1
	return n


func _first_unsolved_in_chapter(ci: int) -> int:
	var idxs := _chapter_levels(ci)
	for i in idxs:
		if not progress["solved"].has(str(i)):
			return i
	if idxs.size() > 0:
		return idxs[0]
	return 0


func _chapter_rect(ci: int) -> Rect2:
	return Rect2(20, 98 + ci * 80, 320, 74)


# ---------------------------------------------------------------------- drawing

func _offsets() -> Vector2:
	var vw := size.x
	var vh := size.y
	if vw <= 0.0:
		vw = W
	if vh <= 0.0:
		vh = H
	return Vector2((vw - W) * 0.5, (vh - H) * 0.5)


func _draw() -> void:
	draw_set_transform(_offsets(), 0.0, Vector2.ONE)
	match screen:
		"title":
			_draw_title()
		"chapters":
			_draw_chapters()
		"settings":
			_draw_settings()
		_:
			_draw_game()


func _draw_backdrop(o: Vector2, cw: float, chh: float) -> void:
	draw_rect(Rect2(-o.x, -o.y, cw, chh), BG)
	# faint clay strata bands
	for i in range(7):
		var y := 70.0 + i * 86.0
		draw_arc(Vector2(-30 + i * 40, y), 260.0, -0.35, 0.35, 24, Color(1, 1, 1, 0.020), 18.0)
	draw_circle(Vector2(330, 40), 120.0, Color(0.86, 0.55, 0.25, 0.035))
	# on wider canvases (iPad 4:3) extend the strata and the ember glow into the margins
	if o.x > 4.0:
		draw_circle(Vector2(-o.x + 12, chh - o.y - 70.0), 150.0, Color(0.86, 0.55, 0.25, 0.030))
		draw_circle(Vector2(cw - o.x - 8, o.y + 120.0), 90.0, Color(0.86, 0.55, 0.25, 0.022))
		for i in range(7):
			var y2 := 70.0 + i * 86.0
			draw_arc(Vector2(-o.x - 30 + i * 44, y2), 190.0, -0.42, 0.42, 18, Color(1, 1, 1, 0.020), 18.0)


func _draw_round_rect(r: Rect2, col: Color, radius: int = 14) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


func _draw_round_outline(r: Rect2, col: Color, width: int = 2, radius: int = 14) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = col
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


func _draw_text(font: Font, text: String, pos: Vector2, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(font, pos, text, align, width, size, col)


func _draw_title() -> void:
	_draw_backdrop(_offsets(), maxf(size.x, W), maxf(size.y, H))
	var font: Font = ThemeDB.fallback_font
	# top eyebrow
	_draw_text(font, "COMPILE  ERRORS", Vector2(0, 84), 15, Color(EMBER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, W)
	# clay tablet hero
	var tab := Rect2(38, 122, 284, 262)
	_draw_round_rect(Rect2(tab.position.x + 5, tab.position.y + 8, tab.size.x, tab.size.y), Color(0, 0, 0, 0.35), 22)
	_draw_round_rect(tab, CLAY, 22)
	_draw_round_outline(Rect2(tab.position.x + 7, tab.position.y + 7, tab.size.x - 14, tab.size.y - 14), Color(0.36, 0.22, 0.10, 0.45), 2, 16)
	_draw_text(font, "ONE", Vector2(0, 176), 38, INK, HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "EXTRA", Vector2(0, 218), 44, INK, HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "STROKE", Vector2(0, 262), 44, INK, HORIZONTAL_ALIGNMENT_CENTER, W)
	draw_line(Vector2(96, 279), Vector2(264, 279), Color(0.30, 0.18, 0.08, 0.5), 2.0)
	_draw_text(font, "a tablet puzzle in thirty lines", Vector2(0, 303), 13, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, W)
	# mini equation chip inside tablet
	_draw_round_rect(Rect2(116, 320, 128, 42), Color(0.16, 0.10, 0.06, 0.22), 10)
	_draw_text(font, "4 + 4 = 9", Vector2(0, 348), 21, Color(CREAM, 0.95), HORIZONTAL_ALIGNMENT_CENTER, W)

	# primary action
	var solved_count: int = progress["solved"].size()
	var begin_label := "BEGIN THE TABLETS"
	if solved_count >= levels.size() and levels.size() > 0:
		begin_label = "ALL TRUE  ·  START OVER"
	elif solved_count > 0:
		begin_label = "CONTINUE  ·  TABLET %02d" % (_first_unsolved() + 1)
	_draw_round_rect(Rect2(60, 446, 240, 54), EMBER, 16)
	_draw_text(font, begin_label, Vector2(0, 479), 16, Color("1b120b"), HORIZONTAL_ALIGNMENT_CENTER, W)

	# secondary row: chapters · daily · settings
	_draw_round_outline(Rect2(38, 514, 88, 44), Color(CREAM, 0.34), 2, 13)
	_draw_text(font, "CHAPTERS", Vector2(38, 541), 12, Color(CREAM, 0.82), HORIZONTAL_ALIGNMENT_CENTER, 88)
	var daily_done: bool = progress["daily"].has(_today())
	_draw_round_outline(Rect2(136, 514, 88, 44), Color(SIGIL, 0.75) if daily_done else Color(EMBER, 0.62), 2, 13)
	_draw_text(font, "DAILY", Vector2(136, 541), 12, Color(SIGIL, 0.95) if daily_done else Color(EMBER, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 88)
	if daily_done:
		draw_circle(Vector2(214, 525), 3.2, SIGIL)
	_draw_round_outline(Rect2(234, 514, 88, 44), Color(CREAM, 0.26), 2, 13)
	_draw_text(font, "SETTINGS", Vector2(234, 541), 12, Color(CREAM, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 88)

	var n_levels: int = levels.size()
	_draw_text(font, "%d TABLETS  ·  6 CHAPTERS  ·  ONE DAILY TABLET" % n_levels, Vector2(0, 596), 11, Color(CREAM, 0.42), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "no timer  ·  no fail  ·  offline", Vector2(0, 620), 11, Color(CREAM, 0.30), HORIZONTAL_ALIGNMENT_CENTER, W)


func _draw_header(font: Font, back_label: String, right: String, right_col: Color) -> void:
	_draw_text(font, back_label, Vector2(18, 34), 13, Color(CREAM, 0.65))
	_draw_text(font, right, Vector2(W - 146, 34), 13, right_col, HORIZONTAL_ALIGNMENT_RIGHT, 130)


func _draw_chapters() -> void:
	_draw_backdrop(_offsets(), maxf(size.x, W), maxf(size.y, H))
	var font: Font = ThemeDB.fallback_font
	var solved_count: int = progress["solved"].size()
	_draw_header(font, "‹  TABLETS", "%d / %d TRUE" % [solved_count, levels.size()], Color(CREAM, 0.55))
	_draw_text(font, "THE SIX CHAPTERS", Vector2(0, 80), 12, Color(EMBER, 0.9), HORIZONTAL_ALIGNMENT_CENTER, W)
	for ci in range(E.CHAPTERS.size()):
		var c: Dictionary = E.CHAPTERS[ci]
		var r := _chapter_rect(ci)
		var got := _chapter_solved(ci)
		var total: int = _chapter_levels(ci).size()
		var done := total > 0 and got >= total
		_draw_round_rect(Rect2(r.position.x, r.position.y + 2, r.size.x, r.size.y), Color(0, 0, 0, 0.25), 16)
		_draw_round_rect(r, PANEL, 16)
		_draw_round_outline(r, Color(SIGIL, 0.65) if done else Color(CREAM, 0.13), 2, 16)
		# numeral column
		_draw_text(font, str(c["numeral"]), Vector2(34, r.position.y + 46), 22, Color(SIGIL, 0.95) if done else EMBER, HORIZONTAL_ALIGNMENT_CENTER, 46)
		# divider
		draw_line(Vector2(86, r.position.y + 14), Vector2(86, r.position.y + r.size.y - 14), Color(CREAM, 0.10), 1.0)
		_draw_text(font, str(c["name"]), Vector2(98, r.position.y + 29), 15, Color(CREAM, 0.93))
		_draw_text(font, "%s   ·   %d / %d" % [str(c["rule"]), got, total], Vector2(98, r.position.y + 48), 11, Color(CREAM, 0.52))
		var bar := Rect2(98, r.position.y + 58, 224, 3)
		draw_rect(bar, Color(CREAM, 0.10))
		if total > 0:
			var fill_col := SIGIL if done else EMBER
			draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * float(got) / float(total), bar.size.y), Color(fill_col, 0.88))
	_draw_text(font, "tap a chapter to open its first unsolved tablet", Vector2(0, 610), 10, Color(CREAM, 0.32), HORIZONTAL_ALIGNMENT_CENTER, W)


func _draw_settings() -> void:
	_draw_backdrop(_offsets(), maxf(size.x, W), maxf(size.y, H))
	var font: Font = ThemeDB.fallback_font
	_draw_header(font, "‹  TABLETS", "", Color(CREAM, 0.55))
	_draw_text(font, "SETTINGS", Vector2(0, 100), 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER, W)
	draw_line(Vector2(120, 118), Vector2(240, 118), Color(CREAM, 0.18), 1.0)

	# sound row
	var sr := Rect2(32, 144, 296, 60)
	_draw_round_rect(sr, PANEL, 14)
	_draw_round_outline(sr, Color(CREAM, 0.12), 2, 14)
	_draw_text(font, "SOUND EFFECTS", Vector2(50, 180), 14, Color(CREAM, 0.90))
	var on := _sound_on()
	var scol := SIGIL if on else Color(CREAM, 0.45)
	_draw_text(font, "ON" if on else "OFF", Vector2(218, 181), 15, scol, HORIZONTAL_ALIGNMENT_RIGHT, 74)
	draw_circle(Vector2(304, 175), 6.0, scol)

	# reset row
	var er := Rect2(32, 216, 296, 60)
	var armed := reset_armed_t > 0.0
	_draw_round_rect(er, PANEL, 14)
	_draw_round_outline(er, Color(WARN, 0.85) if armed else Color(CREAM, 0.12), 2, 14)
	_draw_text(font, "TAP AGAIN TO ERASE" if armed else "RESET PROGRESS", Vector2(50, 243), 14, WARN if armed else Color(CREAM, 0.90))
	_draw_text(font, "This cannot be undone." if armed else "Clears every solved tablet and daily mark.", Vector2(50, 262), 10, Color(CREAM, 0.48))

	if msg != "":
		_draw_text(font, msg, Vector2(0, 308), 13, Color(SIGIL, 0.95), HORIZONTAL_ALIGNMENT_CENTER, W)

	# about block
	_draw_text(font, "COMPILE  ERRORS", Vector2(0, 400), 11, Color(EMBER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "One Extra Stroke", Vector2(0, 430), 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "%d tablets  ·  6 chapters  ·  one daily tablet" % levels.size(), Vector2(0, 456), 12, Color(CREAM, 0.55), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "Version 1.0", Vector2(0, 500), 10, Color(CREAM, 0.42), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "Fully offline  ·  no ads  ·  no IAP  ·  no tracking", Vector2(0, 522), 11, Color(CREAM, 0.42), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "No data is collected.", Vector2(0, 544), 11, Color(CREAM, 0.42), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "a Compile Errors puzzle", Vector2(0, 610), 10, Color(CREAM, 0.22), HORIZONTAL_ALIGNMENT_CENTER, W)


func _draw_game() -> void:
	_draw_backdrop(_offsets(), maxf(size.x, W), maxf(size.y, H))
	var font: Font = ThemeDB.fallback_font
	buttons = []
	var tag := ""
	var chapter_label := ""
	if is_daily:
		tag = "daily"
		chapter_label = "DAILY TABLET  ·  %s" % E.pretty_date(daily_date)
	else:
		var lv: Dictionary = levels[level_index]
		tag = str(lv.get("tag", "add1"))
		var labels: Dictionary = E.level_tag_labels()
		chapter_label = str(labels.get(tag, "THE TABLETS"))

	# header
	_draw_header(font, "‹  BACK" if is_daily else "‹  TABLETS", "DAILY" if is_daily else "%02d / %d" % [level_index + 1, levels.size()], Color(CREAM, 0.55))
	# chapter line
	_draw_text(font, chapter_label, Vector2(0, 74), 12, Color(EMBER, 0.9), HORIZONTAL_ALIGNMENT_CENTER, W)
	# thin progress line: campaign position, or daily slate filled when true
	var frac := 0.0
	if is_daily:
		frac = 1.0 if progress["daily"].has(daily_date) else 0.0
	else:
		frac = float(level_index + 1) / float(maxi(1, levels.size()))
	draw_rect(Rect2(48, 88, 264, 3), Color(CREAM, 0.10))
	draw_rect(Rect2(48, 88, 264 * frac, 3), Color(EMBER, 0.8))

	# tablet panel
	var tab := Rect2(22, 122, 316, 236)
	draw_rect(Rect2(tab.position.x + 4, tab.position.y + 7, tab.size.x, tab.size.y), Color(0, 0, 0, 0.35))
	_draw_round_rect(tab, CLAY, 20)
	_draw_round_outline(Rect2(tab.position.x + 7, tab.position.y + 7, tab.size.x - 14, tab.size.y - 14), Color(0.36, 0.22, 0.10, 0.45), 2, 14)
	# tablet caption
	var caption := "DAILY  ·  %s" % E.pretty_date(daily_date) if is_daily else "TABLET  %02d" % (level_index + 1)
	_draw_text(font, caption, Vector2(0, 152), 10, Color(INK_SOFT, 0.9), HORIZONTAL_ALIGNMENT_CENTER, W)

	# equation
	var shake := Vector2.ZERO
	if shake_t > 0.0:
		shake = Vector2(sin(shake_t * 80.0) * 3.0, 0)
		for g in glyph_layout:
			if g["kind"] == "digit":
				g["rect"].position += shake
	_draw_equation(font)
	if shake_t > 0.0:
		for g in glyph_layout:
			if g["kind"] == "digit":
				g["rect"].position -= shake

	# instruction / status
	var status_col := Color(CREAM, 0.82)
	if solved_now:
		status_col = Color(SIGIL, 0.95)
	elif msg != "" and (msg.begins_with("That is not") or msg.begins_with("Still")):
		status_col = Color(CREAM, 0.66)
	var text_to_show: String = msg
	if text_to_show == "":
		text_to_show = "One stroke on this tablet is wrong.\nTap a wedge to remove or add it."
	_draw_multiline_center(font, text_to_show, 398.0, 14, status_col, W, 9.0)

	# action buttons
	if solved_now:
		_draw_round_rect(Rect2(70, 452, 220, 54), SIGIL, 16)
		_draw_text(font, "DONE" if is_daily else "NEXT TABLET", Vector2(0, 485), 16, Color("122018"), HORIZONTAL_ALIGNMENT_CENTER, W)
		buttons.append({"id": "next", "rect": Rect2(70, 452, 220, 54)})
	else:
		_draw_round_outline(Rect2(48, 452, 120, 46), Color(CREAM, 0.38), 2, 14)
		_draw_text(font, "RESET", Vector2(0, 481), 14, Color(CREAM, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 120 + 48)
		buttons.append({"id": "reset", "rect": Rect2(48, 452, 120, 46)})
		_draw_round_outline(Rect2(192, 452, 120, 46), Color(EMBER, 0.7), 2, 14)
		_draw_text(font, "HINT", Vector2(192, 481), 14, Color(EMBER, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 120)
		buttons.append({"id": "hint", "rect": Rect2(192, 452, 120, 46)})

	# footer
	var solved_count: int = progress["solved"].size()
	_draw_text(font, "%d / %d TABLETS TRUE" % [solved_count, levels.size()], Vector2(0, 560), 11, Color(CREAM, 0.42), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_text(font, "a Compile Errors puzzle", Vector2(0, 610), 10, Color(CREAM, 0.22), HORIZONTAL_ALIGNMENT_CENTER, W)


func _draw_equation(font: Font) -> void:
	for g in glyph_layout:
		if g["kind"] == "digit":
			var tok: Dictionary = tokens[int(g["index"])]
			var mask := int(tok["mask"])
			var segs: Array = g["segs"]
			var sc: float = g["scale"]
			var w := 7.2 * sc
			var is_pulse_glyph := pulse_t > 0.0 and pulse_i == int(g["index"])
			for b in range(7):
				var seg: Array = segs[b]
				var p1: Vector2 = seg[0]
				var p2: Vector2 = seg[1]
				# groove underlay
				draw_line(p1, p2, GROOVE, w + 2.0, true)
				draw_circle(p1, (w + 2.0) * 0.5, GROOVE)
				draw_circle(p2, (w + 2.0) * 0.5, GROOVE)
			for b in range(7):
				var seg: Array = segs[b]
				if (mask & (1 << b)) == 0:
					continue
				var p1: Vector2 = seg[0]
				var p2: Vector2 = seg[1]
				var col := INK
				if is_pulse_glyph and (pulse_bit == -1 or pulse_bit == b):
					col = EMBER.lerp(INK, 0.35)
				draw_line(p1, p2, col, w, true)
				draw_circle(p1, w * 0.5, col)
				draw_circle(p2, w * 0.5, col)
				# highlight bevel
				draw_line(p1 + Vector2(0, -w * 0.22), p2 + Vector2(0, -w * 0.22), Color(1, 0.9, 0.75, 0.10), w * 0.25, true)
			# if glyph invalid, draw a small notched warning line under it
			if E.mask_to_digit(mask) == "":
				draw_line(Vector2(g["rect"].position.x + 4, g["rect"].end.y + 4), Vector2(g["rect"].end.x - 4, g["rect"].end.y + 4), WARN, 2.0, true)
		else:
			var sym := str(tokens[int(g["index"])].get("sym", "="))
			var r: Rect2 = g["rect"]
			var shown := sym
			if sym == "*":
				shown = "×"
			var fs := int(40.0 * float(g["scale"]))
			var tw := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			draw_string(font, Vector2(r.position.x + (r.size.x - tw) * 0.5, r.position.y + r.size.y * 0.5 + fs * 0.34), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)


func _draw_multiline_center(font: Font, text: String, y: float, size: int, col: Color, width: float, line_h: float) -> void:
	var lines := text.split("\n")
	for i in range(lines.size()):
		_draw_text(font, lines[i], Vector2(0, y + i * (size + line_h)), size, col, HORIZONTAL_ALIGNMENT_CENTER, width)


func _buttons_now() -> Dictionary:
	var bs := {}
	match screen:
		"title":
			bs["begin"] = Rect2(60, 446, 240, 54)
			bs["chapters"] = Rect2(38, 514, 88, 44)
			bs["daily"] = Rect2(136, 514, 88, 44)
			bs["settings"] = Rect2(234, 514, 88, 44)
		"chapters":
			bs["back"] = Rect2(10, 12, 90, 34)
			for ci in range(E.CHAPTERS.size()):
				bs["chapter:%d" % ci] = _chapter_rect(ci)
		"settings":
			bs["back"] = Rect2(10, 12, 90, 34)
			bs["sound"] = Rect2(32, 144, 296, 60)
			bs["erase"] = Rect2(32, 216, 296, 60)
		"game":
			bs["back"] = Rect2(10, 12, 90, 34)
			if solved_now:
				bs["next"] = Rect2(70, 452, 220, 54)
			else:
				bs["reset"] = Rect2(48, 452, 120, 46)
				bs["hint"] = Rect2(192, 452, 120, 46)
	return bs
