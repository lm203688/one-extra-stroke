extends SceneTree
## Headless rule + level integrity tests for One Extra Stroke.

const E = preload("res://scripts/engine.gd")


func _initialize() -> void:
	var fails := 0
	var total := 0

	# --- rule unit tests
	var t := E.parse("4+4=9")
	var parsed: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	print("levels loaded: ", parsed.size())

	var tags := {}
	for idx in range(parsed.size()):
		var lv: Dictionary = parsed[idx]
		var start: Array = E.parse(str(lv["start"]))
		var final: Array = E.parse(str(lv["final"]))
		# 1. start must be a well-formed false tablet of valid digits
		total += 1
		if not E.digits_valid(start):
			print("FAIL start invalid glyph: ", lv["start"]); fails += 1
		total += 1
		if E.is_true(start):
			print("FAIL start already true: ", lv["start"]); fails += 1
		# 2. exactly one single-stroke toggle yields a true tablet
		var sols: Array = E.solutions(start)
		total += 1
		if sols.size() != 1:
			print("FAIL solutions != 1: ", lv["start"], " -> ", sols.size()); fails += 1
		elif sols[0]["board"] != lv["final"]:
			print("FAIL final mismatch: ", lv["start"], " expected ", lv["final"], " got ", sols[0]["board"]); fails += 1
		# 3. final must itself be true and require exactly one toggle back
		total += 1
		if not E.is_true(final):
			print("FAIL final not true: ", lv["final"]); fails += 1
		# 4. toggle is exactly one segment (start and final differ in one bit on one glyph)
		total += 1
		var diffs := 0
		var diff_idx := -1
		var diff_bit := -1
		for i in range(start.size()):
			if start[i]["kind"] == "digit":
				var x := int(start[i]["mask"]) ^ int(final[i]["mask"])
				if x != 0:
					var pc := 0
					for bb in range(7):
						if (x & (1 << bb)) != 0:
							pc += 1
					diffs += pc
					for b in range(7):
						if (x & (1 << b)) != 0:
							diff_idx = i
							diff_bit = b
		if diffs != 1:
			print("FAIL not one stroke: ", lv["start"], " -> ", lv["final"]); fails += 1
		elif diff_idx != int(sols[0]["index"]) or diff_bit != int(sols[0]["bit"]):
			print("FAIL solve coords mismatch: ", lv["start"]); fails += 1
		tags[str(lv["tag"])] = int(tags.get(str(lv["tag"]), 0)) + 1

	# 5. chapter composition: 6 chapters, 10 levels each, 60 total
	total += 1
	if parsed.size() != 60:
		print("FAIL level count ", parsed.size()); fails += 1
	total += 1
	if tags.size() != 6:
		print("FAIL chapter count ", tags); fails += 1
	for k in tags:
		total += 1
		if int(tags[k]) != 10:
			print("FAIL chapter size ", k, tags[k]); fails += 1

	# 6. invalid glyph is evaluated false
	total += 1
	var weird: Array = E.toggle(E.parse("4+4=9"), 4, 2)
	if E.is_true(weird) or E.digits_valid(weird):
		print("FAIL invalid glyph handling"); fails += 1
	# 7. subtraction and multiplication parse
	total += 1
	if not E.is_true(E.parse("7-3=4")):
		print("FAIL subtraction"); fails += 1
	total += 1
	if not E.is_true(E.parse("6*7=42")):
		print("FAIL multiplication"); fails += 1
	# 8. three-term mixed
	total += 1
	if not E.is_true(E.parse("15+48-33=30")):
		print("FAIL mixed"); fails += 1
	# 9. wrong mixed
	total += 1
	if E.is_true(E.parse("15+48-33=22")):
		print("FAIL mixed false"); fails += 1


	# --- M2: chapter metadata agrees with the level file
	total += 1
	if E.CHAPTERS.size() != 6:
		print("FAIL chapter metadata size ", E.CHAPTERS.size()); fails += 1
	for ci in range(E.CHAPTERS.size()):
		var ctag := str(E.CHAPTERS[ci]["tag"])
		total += 1
		if int(tags.get(ctag, 0)) != 10:
			print("FAIL chapter tag missing in levels: ", ctag); fails += 1
		total += 1
		if E.chapter_index_of(ctag) != ci:
			print("FAIL chapter_index_of ", ctag); fails += 1
		for k in ["numeral", "name", "label", "rule"]:
			total += 1
			if str(E.CHAPTERS[ci].get(k, "")) == "":
				print("FAIL chapter field ", ctag, " ", k); fails += 1
	total += 1
	if E.chapter_index_of("nope") != -1:
		print("FAIL chapter_index_of unknown"); fails += 1
	total += 1
	if E.pretty_date("2026-12-28") != "28 DEC 2026" or E.pretty_date("2027-01-01") != "1 JAN 2027":
		print("FAIL pretty_date ", E.pretty_date("2026-12-28")); fails += 1

	# --- M2: daily tablet is seeded by date, always unique-solution and deterministic
	total += 1
	if E.date_seed("2026-12-28") == E.date_seed("2026-12-29") or E.date_seed("2026-12-28") != E.date_seed("2026-12-28"):
		print("FAIL date_seed"); fails += 1
	var seen_starts := {}
	var fam_count := {}
	var fallbacks := 0
	var d0 := int(Time.get_unix_time_from_datetime_string("2026-01-01T00:00:00"))
	for day in range(366):
		var ds := Time.get_date_string_from_unix_time(d0 + day * 86400)
		var p: Dictionary = E.daily_puzzle(ds)
		var st: Array = E.parse(str(p["start"]))
		var sols: Array = E.solutions(st)
		total += 1
		if not E.digits_valid(st) or E.is_true(st):
			print("FAIL daily start state ", ds, " ", p["start"]); fails += 1
		total += 1
		if sols.size() != 1 or str(sols[0]["board"]) != str(p["final"]):
			print("FAIL daily uniqueness ", ds, " ", p["start"], " -> ", sols.size()); fails += 1
		elif int(sols[0]["index"]) != int(p["solve"][0]) or int(sols[0]["bit"]) != int(p["solve"][1]):
			print("FAIL daily solve coords ", ds); fails += 1
		total += 1
		if not E.is_true(E.parse(str(p["final"]))):
			print("FAIL daily final not true ", ds, " ", p["final"]); fails += 1
		total += 1
		if str(p.get("date", "")) != ds or str(p.get("family", "")) == "":
			print("FAIL daily metadata ", ds); fails += 1
		if str(p["start"]) == "4+4=9" and str(p["final"]) == "4+4=8":
			fallbacks += 1
		seen_starts[str(p["start"])] = true
		fam_count[str(p["family"])] = int(fam_count.get(str(p["family"]), 0)) + 1
	total += 1
	if fallbacks != 0:
		print("FAIL daily fallback reached ", fallbacks); fails += 1
	total += 1
	if seen_starts.size() < 300:
		print("FAIL daily variety ", seen_starts.size()); fails += 1
	total += 1
	if fam_count.size() < 4:
		print("FAIL daily families ", fam_count); fails += 1
	total += 1
	if E.daily_puzzle("2026-12-28") != E.daily_puzzle("2026-12-28"):
		print("FAIL daily determinism"); fails += 1
	total += 1
	if E.daily_puzzle("2026-12-28")["start"] == E.daily_puzzle("2026-12-29")["start"] and E.daily_puzzle("2026-12-28")["final"] == E.daily_puzzle("2026-12-29")["final"]:
		print("FAIL daily repeats on consecutive days"); fails += 1

	print("checks: ", total, " fails: ", fails)
	if fails == 0:
		print("ALL RULES TESTS PASSED")
	quit(0 if fails == 0 else 1)
