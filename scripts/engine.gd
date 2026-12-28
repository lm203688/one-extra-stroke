extends RefCounted
## Pure rules for One Extra Stroke. No UI, no engine state.

const SEG_ORDER := ["a", "b", "c", "d", "e", "f", "g"]
const DIGIT_SEGS := {
	"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
	"5": "afgcd", "6": "afgecd", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}

static func seg_bit(s: String) -> int:
	return 1 << SEG_ORDER.find(s)

static func digit_mask(d: String) -> int:
	var m := 0
	for s in DIGIT_SEGS[d]:
		m |= seg_bit(s)
	return m

static func mask_to_digit(mask: int) -> String:
	for d in DIGIT_SEGS:
		if digit_mask(d) == mask:
			return d
	return ""

static func parse(expr: String) -> Array:
	## "59+16=77" -> [{kind:"digit", mask:int}, {kind:"op", sym:"+"}, ...]
	var out: Array = []
	for ch in expr:
		if ch >= "0" and ch <= "9":
			out.append({"kind": "digit", "mask": digit_mask(ch)})
		else:
			out.append({"kind": "op", "sym": ch})
	return out

static func board_string(tokens: Array) -> String:
	var s := ""
	for t in tokens:
		if t["kind"] == "digit":
			var d := mask_to_digit(int(t["mask"]))
			s += d if d != "" else "?"
		else:
			s += str(t["sym"])
	return s

static func digits_valid(tokens: Array) -> bool:
	for t in tokens:
		if t["kind"] == "digit" and mask_to_digit(int(t["mask"])) == "":
			return false
	return true

static func _eval_side(s: String) -> float:
	## Grammar: number (op number)*, ops + - *
	var total := 0.0
	var current := 0.0
	var pending := "+"
	var i := 0
	while i < s.length():
		var ch := s[i]
		if ch >= "0" and ch <= "9":
			var num := 0.0
			while i < s.length() and s[i] >= "0" and s[i] <= "9":
				num = num * 10.0 + float(int(s[i]))
				i += 1
			if pending == "+":
				total += current
				current = num
			elif pending == "-":
				total += current
				current = -num
			elif pending == "*":
				current = current * num
		elif ch == "+" or ch == "-" or ch == "*":
			pending = ch
			i += 1
		else:
			return NAN
	return total + current

static func is_true(tokens: Array) -> bool:
	if not digits_valid(tokens):
		return false
	var s := board_string(tokens)
	var parts := s.split("=")
	if parts.size() != 2:
		return false
	var l := _eval_side(parts[0])
	var r := _eval_side(parts[1])
	if is_nan(l) or is_nan(r):
		return false
	return absf(l - r) < 0.0001

static func toggle(tokens: Array, idx: int, bit: int) -> Array:
	var out: Array = []
	for t in tokens:
		out.append(t.duplicate())
	if out[idx]["kind"] == "digit":
		out[idx]["mask"] = int(out[idx]["mask"]) ^ (1 << bit)
	return out

static func solutions(tokens: Array) -> Array:
	## Every single-stroke toggle on a digit that yields a true, fully valid tablet.
	var sols: Array = []
	for i in range(tokens.size()):
		if tokens[i]["kind"] != "digit":
			continue
		for b in range(7):
			var t2 := toggle(tokens, i, b)
			if is_true(t2):
				sols.append({"index": i, "bit": b, "board": board_string(t2)})
	return sols

const CHAPTERS := [
	{"tag": "add1", "numeral": "I", "name": "The Apprentice's Tablet", "label": "I · THE APPRENTICE'S TABLET", "rule": "one-digit addition"},
	{"tag": "sub1", "numeral": "II", "name": "The Gatekeeper's Tally", "label": "II · THE GATEKEEPER'S TALLY", "rule": "one-digit subtraction"},
	{"tag": "add2", "numeral": "III", "name": "The Courthouse Ledger", "label": "III · THE COURTHOUSE LEDGER", "rule": "two-digit addition"},
	{"tag": "sub2", "numeral": "IV", "name": "The Quartermaster's Debt", "label": "IV · THE QUARTERMASTER'S DEBT", "rule": "two-digit subtraction"},
	{"tag": "mix", "numeral": "V", "name": "The Stone Room", "label": "V · THE STONE ROOM", "rule": "three-term mixed"},
	{"tag": "mul", "numeral": "VI", "name": "The Clay Market", "label": "VI · THE CLAY MARKET", "rule": "one-digit multiplication"},
]

const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

static func level_tag_labels() -> Dictionary:
	var out := {}
	for c in CHAPTERS:
		out[str(c["tag"])] = str(c["label"])
	return out

static func chapter_index_of(tag: String) -> int:
	for i in range(CHAPTERS.size()):
		if str(CHAPTERS[i]["tag"]) == tag:
			return i
	return -1

static func pretty_date(date_str: String) -> String:
	## "2026-12-28" -> "28 DEC 2026"
	var parts := date_str.split("-")
	if parts.size() != 3:
		return date_str
	var mo := clampi(int(parts[1]), 1, 12)
	return "%d %s %s" % [int(parts[2]), MONTHS[mo - 1], parts[0]]

# ---------------------------------------------------------------- daily tablet

static func date_seed(date_str: String) -> int:
	## Stable FNV-1a hash so the daily tablet is the same on every device and version.
	var h := 2166136261
	for i in range(date_str.length()):
		h = ((h ^ date_str.unicode_at(i)) * 16777619) & 0xFFFFFFFF
	return h

static func _daily_true_expr(rng: RandomNumberGenerator) -> Array:
	## Returns [expr, family] for one seeded true equation.
	match rng.randi_range(0, 3):
		0:
			var a := rng.randi_range(12, 79)
			var b := rng.randi_range(12, 98 - a)
			return ["%d+%d=%d" % [a, b, a + b], "add2"]
		1:
			var a := rng.randi_range(31, 99)
			var b := rng.randi_range(12, a - 11)
			return ["%d-%d=%d" % [a, b, a - b], "sub2"]
		2:
			var a := rng.randi_range(3, 9)
			var b := rng.randi_range(3, 9)
			return ["%d*%d=%d" % [a, b, a * b], "mul"]
		_:
			var a := rng.randi_range(11, 58)
			var b := rng.randi_range(11, 39)
			var c := rng.randi_range(2, mini(35, a + b - 1))
			return ["%d+%d-%d=%d" % [a, b, c, a + b - c], "mix"]

static func daily_puzzle(date_str: String) -> Dictionary:
	## Deterministic daily tablet: a true equation with one digit flipped to another
	## valid sign so the tablet is false and exactly one single-stroke toggle restores it.
	var rng := RandomNumberGenerator.new()
	rng.seed = date_seed(date_str)
	for _attempt in range(400):
		var made := _daily_true_expr(rng)
		var expr: String = made[0]
		var truth := parse(expr)
		if not is_true(truth):
			continue
		for _probe in range(28):
			var i := rng.randi_range(0, truth.size() - 1)
			if truth[i]["kind"] != "digit":
				continue
			var b := rng.randi_range(0, 6)
			var start := toggle(truth, i, b)
			if not digits_valid(start) or is_true(start):
				continue
			var sols := solutions(start)
			if sols.size() == 1 and str(sols[0]["board"]) == expr:
				return {
					"date": date_str,
					"start": board_string(start),
					"final": expr,
					"family": str(made[1]),
					"solve": [int(sols[0]["index"]), int(sols[0]["bit"])],
				}
	# Safety net only; tests assert that no date in a full year reaches this branch.
	return {"date": date_str, "start": "4+4=9", "final": "4+4=8", "family": "add1", "solve": [4, 4]}
