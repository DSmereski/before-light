extends "res://scripts/module_base.gd"
## Flying Toilets — TOILETS.AD, ported from the decoded toilets.js reference.
##
## The module stores one sequence (9000) whose frames are separate scene parts:
## 0-2 occupants, 3 toilet, 4-7 flapping wings, 8-16 paper rolls, 17-19
## plungers, and 20 the occasional flying pig. How they go together is not
## guesswork: like the Totally Twisted set it ships a little film (sequence
## 9000's "cels" in index.json — 32 cels, each a stack of frames at fixed
## offsets in a 126x126 box centred on the flier). Checked against the real
## module under Wine at 1024x768: toilets, toilet rolls and the odd plunger are
## each their own flier drawn at their own size (a winged toilet is 108x95),
## all heading down and to the left at exactly 2 across to 1 down, at speeds
## from ~45 to ~140 px/s across, in off the top and right edges; about eight
## are up at once, roughly as many rolls as toilets. The original control panel
## calls its options Crowd, Paper, Occupant and Rude Sounds (the sounds are
## TT_SND.DLL's; not reproduced).

@export var params := {"crowd": "more", "paper": "white", "occupant": "nobody"}

const ART := "toilets"
const SEQ := "9000"
const BOX := 126.0               # the film's cel box, centred on each flier
const FPS := 10.0                # film ticks a second
const CROWD_COUNTS := {"few": 4, "more": 8, "lots more": 12, "not pretty": 18, "phew!": 24}
const MAX_CROWD := 24
## The film's toilet blocks: first cel index per occupant.
const OCCUPANTS := {"nobody": 0, "dumpin' dan": 8, "bessie": 4, "aaron": 12}
## The film's wingbeat (floats so the asset-id scanner leaves them alone).
const FLAP := [0.0, 1.0, 2.0, 3.0, 2.0, 1.0]
const PAPER_CELS := {"cow print": [16.0, 17.0, 18.0], "pastel": [19.0, 20.0, 21.0], "white": [22.0, 23.0, 24.0]}
const PLUNGER_CELS := [25.0, 26.0, 27.0]
const PIG := 28                  # cels 28-31: the pig rides along
const PIG_CHANCE := 0.1
const PLUNGER_CHANCE := 0.08
const ROLL_SHARE := 0.5          # rolls to toilets, about even
## Down and to the left at exactly 2 across to 1 down (unit vector), with the
## speed measured along it so the horizontal component is 45..140 px/s.
const HEADING := Vector2(-0.8944272, 0.4472136)
const MIN_SPEED := 50.3115295    # 45 * sqrt(5) / 2
const MAX_SPEED := 156.5247584   # 140 * sqrt(5) / 2

var _rng := RandomNumberGenerator.new()
var _cels: Array = []            # each cel: [{frame, dx, dy}, ...] layers, bottom first
var _objects: Array = []
var _size := Vector2.ZERO


func _ready() -> void:
	_rng.seed = 0xDEADC0DE
	_load_cels()


## The film's cels straight out of the vendored index.json — never hand-rolled.
func _load_cels() -> void:
	_cels = []
	var f := FileAccess.open("res://assets/ad/%s/index.json" % ART, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	f = null
	if typeof(data) != TYPE_DICTIONARY:
		return
	var films: Variant = (data as Dictionary).get("films", {})
	if typeof(films) != TYPE_DICTIONARY:
		return
	var film: Variant = (films as Dictionary).get(SEQ, {})
	if typeof(film) != TYPE_DICTIONARY:
		return
	var cels: Variant = (film as Dictionary).get("cels", [])
	if typeof(cels) != TYPE_ARRAY:
		return
	for cel in cels:
		var layers: Array = []
		for entry in cel:
			var parts: Array = (entry as Array).duplicate()
			parts.pop_front()                    # sequence id
			var frame_i := int(parts.pop_front())
			parts.pop_front()                    # layer
			parts.pop_front()                    # unused
			layers.append({"frame": frame_i, "dx": float(parts.pop_front()), "dy": float(parts.pop_front())})
		_cels.append(layers)


func _resolve_count() -> int:
	var o: Variant = params.get("crowd", "more")
	var n := -1
	if typeof(o) == TYPE_INT or typeof(o) == TYPE_FLOAT:
		n = int(o)
	else:
		var s := str(o).strip_edges().to_lower()
		if CROWD_COUNTS.has(s):
			n = int(CROWD_COUNTS[s])
		elif s.is_valid_int():
			n = s.to_int()
	if n <= 0:
		n = int(CROWD_COUNTS["more"])
	return clampi(n, 1, MAX_CROWD)


func _cel_list(src: Array) -> Array:
	var out: Array = []
	for v in src:
		out.append(int(v))
	return out


## One flier: a cel cycle (toilet with an occupant, a paper roll, or a plunger),
## a speed on the shared heading, and an entry point. Fresh starts scatter
## across the screen or it takes a minute to fill.
func _launch(w: float, h: float, scattered: bool) -> Dictionary:
	var o := {
		"speed": _rng.randf_range(MIN_SPEED, MAX_SPEED),
		"tick": _rng.randf_range(0.0, 6.0),
		"cels": [],
		"x": 0.0,
		"y": 0.0,
	}
	var r := _rng.randf()
	var cels: Array = []
	if r < PLUNGER_CHANCE:
		cels = _cel_list(PLUNGER_CELS)
	elif r < ROLL_SHARE:
		var paper := str(params.get("paper", "white")).to_lower()
		var key := "white"
		if paper == "random":
			var names: Array = PAPER_CELS.keys()
			key = str(names[_rng.randi_range(0, names.size() - 1)])
		elif PAPER_CELS.has(paper):
			key = paper
		cels = _cel_list(PAPER_CELS[key])
	else:
		var who := str(params.get("occupant", "nobody")).to_lower()
		if who == "random":
			var names: Array = OCCUPANTS.keys()
			who = str(names[_rng.randi_range(0, names.size() - 1)])
		var first := 0
		if OCCUPANTS.has(who):
			first = int(OCCUPANTS[who])
		if who == "aaron" and _rng.randf() < PIG_CHANCE:
			first = PIG
		for k in FLAP:
			cels.append(first + int(k))
	o["cels"] = cels
	if scattered:
		o["x"] = _rng.randf_range(-BOX * 0.5, w + BOX * 0.5)
		o["y"] = _rng.randf_range(-BOX * 0.5, h + BOX * 0.5)
	elif _rng.randf() < h / maxf(1.0, w + h):
		o["x"] = w + BOX * 0.5              # in from the right
		o["y"] = _rng.randf_range(-BOX * 0.5, h * 0.75)
	else:
		o["x"] = _rng.randf_range(0.0, w + BOX * 0.5)  # in from the top
		o["y"] = -BOX * 0.5
	return o


func _reset(w: float, h: float) -> void:
	_objects = []
	for i in _resolve_count():
		_objects.append(_launch(w, h, true))


## One cel: its frames stacked by layer at their offsets in the 126 box, which
## is centred on the flier.
func _draw_cel(cel_idx: int, cx: float, cy: float) -> void:
	if cel_idx < 0 or cel_idx >= _cels.size():
		return
	var art := AdArt.for_module(ART)
	var layers: Array = _cels[cel_idx]
	for layer in layers:
		var fi := int(layer["frame"])
		var fr := art.frame_rect(SEQ, fi)
		var centre := Vector2(
			cx - BOX * 0.5 + float(layer["dx"]) + fr.size.x * 0.5,
			cy - BOX * 0.5 + float(layer["dy"]) + fr.size.y * 0.5)
		art.draw_frame(self, SEQ, fi, centre)


func _frame(_now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _cels.is_empty():
		return  # film data missing; nothing to fly
	if size != _size:
		_size = size
		_reset(size.x, size.y)
	for i in _objects.size():
		var o: Dictionary = _objects[i]
		o["x"] = float(o["x"]) + HEADING.x * float(o["speed"]) * delta
		o["y"] = float(o["y"]) + HEADING.y * float(o["speed"]) * delta
		o["tick"] = float(o["tick"]) + FPS * delta
		if float(o["x"]) < -BOX or float(o["y"]) > size.y + BOX:
			_objects[i] = _launch(size.x, size.y, false)
	for o in _objects:
		var cels: Array = o["cels"]
		if cels.is_empty():
			continue
		var ci := int(float(o["tick"])) % cels.size()
		_draw_cel(int(cels[ci]), float(o["x"]), float(o["y"]))
