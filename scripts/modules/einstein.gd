extends "res://scripts/module_base.gd"
## Port of After Dark's Einstein (EINSTEIN.AD), from the reference JS
## (after-dark-ref all/modules/einstein.js, checked against the module under
## Wine at 24- and 8-bit over five runs).
##
## Somebody kept in after class at the blackboard. EINSTEIN.AD ships no
## pictures but its chalk: a handwriting font, one glyph per character code,
## stored as the pen's path a pixel at a time - so the letters here are drawn
## stroke by stroke along the original's own strokes (assets/ad/einstein/
## index.json: 91 glyphs, fifteen equations built from whole pieces of
## physics, fifty lines to be written out). Codes 128 and up are dB/dt, rho
## over epsilon-nought, the square root of 1 - v^2/c^2.
##
## From the captures: black screen, white chalk one pixel wide, the font at its
## own size; equations written one after another along the top row from x 9
## (baseline about 46), three spaces apart, at roughly 60 px of row a second;
## when the next will not fit, the whole board is wiped left to right in a few
## tenths of a second and it starts again. Errors write the wrong letter now
## and then, noticed straight away and rubbed out; Neatness wobbles the hand.
## A board of written-out lines is kept rare (LINES_CHANCE 0.2), as in the
## reference - every capture wrote equations.

const ERRORS: Array = ["never", "rarely", "seldom", "occasionally", "frequently", "almost always"]
const MISTAKE: Array = [0.0, 0.004, 0.01, 0.025, 0.06, 0.15]
const NEATNESS: Array = ["very", "not very", "pretty bad", "really bad", "ugly ugly ugly", "chalk disaster"]
const WOBBLE: Array = [0.0, 0.4, 0.9, 1.6, 2.6, 4.0]
const LINES: Array = ["1", "5", "10", "20", "fill screen"]
## Chalk steps a second: a row of equations ~950 px across took 13-15 s.
const PACE: float = 240.0
## Where the first row's pen starts, the gap between equations, and how far
## down the next row would be (measured off 1024x768 captures).
const LEFT: float = 9.0
const BASE: float = 46.0
const ROW: float = 80.0
## Three spaces between equations, by glyph advance.
const GAP_CHARS: int = 3
## How often a board is lines rather than equations.
const LINES_CHANCE: float = 0.2

@export var params: Dictionary = {"errors": 2, "neatness": 2, "lines": 4}

var _rng := RandomNumberGenerator.new()
var _mistake: float = 0.01
var _wobble: float = 0.9
## Infinity for "fill screen".
var _lines: float = INF
var _glyphs: Dictionary = {}
var _equations: Array = []
var _lines_data: Array = []
## Written chalk, as segments {a, b} - the board is plain black, so rubbing
## out simply removes them.
var _segs: Array = []
var _state: String = "wait"
var _timer: float = 0.6
var _budget: float = 0.0
var _rows: Array = []
var _row: int = 0
var _col: int = 0
## Pen x for the next character, or -1 at the start of a row.
var _pen: float = -1.0
var _current: Dictionary = {}
var _oops: Dictionary = {}
var _sweep: float = 0.0
var _last_size: Vector2 = Vector2.ZERO

func _ready() -> void:
	_rng.seed = 0xE157E5
	_mistake = float(MISTAKE[clampi(int(params.get("errors", 2)), 0, MISTAKE.size() - 1)])
	_wobble = float(WOBBLE[clampi(int(params.get("neatness", 2)), 0, WOBBLE.size() - 1)])
	var li: int = clampi(int(params.get("lines", 4)), 0, LINES.size() - 1)
	_lines = INF if str(LINES[li]) == "fill screen" else float(str(LINES[li]))
	_load_font()

func _load_font() -> void:
	var p := "res://assets/ad/einstein/index.json"
	if not FileAccess.file_exists(p):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if d is Dictionary:
		_glyphs = (d as Dictionary).get("glyphs", {})
		_equations = (d as Dictionary).get("equations", [])
		_lines_data = (d as Dictionary).get("lines", [])

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _glyphs.is_empty():
		return
	if size != _last_size:
		_last_size = size
		# The font's own pixels, on any screen; a fresh board.
		_segs.clear()
		_state = "wait"
		_timer = 0.6
	match _state:
		"wait":
			_timer -= delta
			if _timer <= 0.0:
				_plan(size)
				_state = "write"
				_budget = 0.0
		"write":
			_write(delta, size)
		"oops":
			_timer -= delta
			if _timer <= 0.0:
				var o: Dictionary = _oops
				_rub(float(o["x"]) + 1.0, float(o["y"]) - 16.0, maxf(1.0, float(o["advance"]) - 1.0), 20.0)
				_state = "write"
		"admire":
			_timer -= delta
			if _timer <= 0.0:
				_state = "erase"
				_sweep = 0.0
		"erase":
			# The wipe runs left to right across the board in a few tenths of a second.
			var from: float = _sweep * size.x
			_sweep = minf(1.0, _sweep + delta / 0.3)
			_rub(from, 0.0, ceilf(_sweep * size.x - from) + 1.0, size.y)
			if _sweep >= 1.0:
				_state = "wait"
				_timer = 0.2
	for seg in _segs:
		draw_line(seg["a"], seg["b"], Color.WHITE, 1.0)

## The glyph for a character code; '$' is not in the font, so it is an S with
## a bar. Falls back to the space glyph, as the JS does.
func _glyph(code: int) -> Dictionary:
	var key := str(code)
	if _glyphs.has(key):
		return _glyphs[key]
	if code == 36 and _glyphs.has("83"):
		var s: Dictionary = _glyphs["83"]
		var steps: Array = s["steps"]
		var ex := 0.0
		var ey := 0.0
		for i in range(0, steps.size(), 2):
			ex += float(steps[i])
			ey += float(steps[i + 1])
		var bar := [roundf(float(s["advance"]) / 2.0) - ex, float(s["top"]) - 2.0 - ey]
		var y: float = float(s["top"]) - 2.0
		while y < 2.0:
			bar.append(0.0)
			bar.append(1.0)
			y += 1.0
		var g := {"top": float(s["top"]) - 2.0, "advance": s["advance"], "steps": steps.duplicate()}
		(g["steps"] as Array).append_array(bar)
		_glyphs[key] = g
		return g
	return {"top": 0.0, "advance": 8.0, "steps": []}

func _width(text: String) -> float:
	var n := 0.0
	for i in range(text.length()):
		n += float(_glyph(text.unicode_at(i))["advance"])
	return n

## Break a line where it would run off the board.
func _wrap(text: String, room: float) -> Array:
	var out: Array = []
	var line := ""
	for word in text.split(" "):
		var next := (line + " " + word) if line != "" else word
		if line != "" and _width(next) > room:
			out.append(line)
			line = word
		else:
			line = next
	if line != "":
		out.append(line)
	return out

## What goes on the next board: usually equations along the top until the next
## will not fit; now and then a line written out the chosen number of times.
func _plan(size: Vector2) -> void:
	var room: float = size.x - LEFT * 2.0
	var text: Array = []
	var gap: float = 22.0
	var eqs: Array = []
	for e in _equations:
		if _width(str(e)) <= room:
			eqs.append(str(e))
	if _rng.randf() >= LINES_CHANCE and not eqs.is_empty():
		var row := ""
		var gap_str := ""
		for i in range(GAP_CHARS):
			gap_str += " "
		for tries in range(40):
			var e := str(eqs[_rng.randi_range(0, eqs.size() - 1)])
			var next := (row + gap_str + e) if row != "" else e
			if _width(next) > room:
				break
			row = next
		text.append(row)
		gap = ROW
	elif not _lines_data.is_empty():
		var rows_n: int = maxi(1, floori((size.y - BASE) / gap) + 1)
		var line := str(_lines_data[_rng.randi_range(0, _lines_data.size() - 1)])
		var wrapped := _wrap(line, room)
		var times: int = int(rows_n / float(wrapped.size())) if is_inf(_lines) else int(_lines)
		for k in range(times):
			text.append_array(wrapped)
		text = text.slice(0, rows_n)
	_rows = []
	for r in range(text.size()):
		_rows.append({
			"text": str(text[r]),
			"x": LEFT,
			"y": (BASE + float(r) * gap),
			"slope": _rng.randf_range(-1.0, 1.0) * _wobble * 0.006,
		})
	_row = 0
	_col = 0
	_pen = -1.0

## Chalk for one character: the steps to draw, placed on the board.
func _chalk(code: int, x: float, y: float) -> Dictionary:
	var gl: Dictionary = _glyph(code)
	var s: float = 1.0 * _rng.randf_range(1.0 - _wobble * 0.02, 1.0 + _wobble * 0.02)
	var jx: float = _rng.randf_range(-1.0, 1.0) * _wobble * 0.4
	var jy: float = _rng.randf_range(-1.0, 1.0) * _wobble * 0.5
	var steps: Array = gl["steps"]
	var pts: Array = []
	var px := 0.0
	var py := 0.0
	for i in range(0, steps.size(), 2):
		var dx: float = float(steps[i])
		var dy: float = float(steps[i + 1])
		var lift: bool = i == 0 or absf(dx) > 1.0 or absf(dy) > 1.0
		px += dx
		py += dy
		pts.append({"x": x + jx + px * s, "y": y + jy + py * s, "lift": lift})
	return {"pts": pts, "at": 0, "advance": float(gl["advance"]), "x": x, "y": y, "code": code, "wrong": false}

func _next_char() -> Dictionary:
	while _row < _rows.size():
		var r: Dictionary = _rows[_row]
		var text: String = str(r["text"])
		if _col < text.length():
			var x: float = float(r["x"]) if _pen < 0.0 else _pen
			var y: float = float(r["y"]) + (x - float(r["x"])) * float(r["slope"])
			var code: int = text.unicode_at(_col)
			# Now and then the wrong letter, noticed straight away.
			if code > 64 and code < 123 and _rng.randf() < _mistake:
				var wrong := _chalk(97 + _rng.randi_range(0, 25), x, y)
				wrong["wrong"] = true
				return wrong
			_col += 1
			var c := _chalk(code, x, y)
			_pen = x + float(c["advance"])
			return c
		_row += 1
		_col = 0
		_pen = -1.0
	return {}

func _write(delta: float, size: Vector2) -> void:
	_budget += PACE * delta
	while _budget >= 1.0 and _state == "write":
		if _current.is_empty():
			_current = _next_char()
			if _current.is_empty():
				# A full board is wiped almost at once.
				_state = "admire"
				_timer = 0.3
				break
		var c: Dictionary = _current
		var pts: Array = c["pts"]
		if int(c["at"]) >= pts.size():
			if bool(c["wrong"]):
				# Rub it out and try again.
				_state = "oops"
				_timer = 0.5
				_oops = c
			_current = {}
			continue
		var at: int = int(c["at"])
		var p: Dictionary = pts[at]
		if not bool(p["lift"]) and at > 0:
			var prev: Dictionary = pts[at - 1]
			_segs.append({"a": Vector2(prev["x"], prev["y"]), "b": Vector2(p["x"], p["y"])})
		c["at"] = at + 1
		_budget -= 1.0

## Rub out a patch: the board is plain black, so the chalk is simply gone.
func _rub(x: float, y: float, w: float, h: float) -> void:
	var x1: float = x + w
	var y1: float = y + h
	for i in range(_segs.size() - 1, -1, -1):
		var seg: Dictionary = _segs[i]
		var a: Vector2 = seg["a"]
		var b: Vector2 = seg["b"]
		var mx: float = (a.x + b.x) * 0.5
		var my: float = (a.y + b.y) * 0.5
		if mx >= x and mx <= x1 and my >= y and my <= y1:
			_segs.remove_at(i)
