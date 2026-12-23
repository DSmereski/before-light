extends "res://scripts/module_base.gd"
## Port of After Dark's Bugs (BUGS.AD), from the reference JS
## (after-dark-ref all/modules/bugs.js).
##
## Creepy crawlies have infested your computer. Jewel, Ants and Flys ship
## pre-rendered headings - a quarter turn from head-up to head-left, with a
## short leg or wing cycle at each - so a heading picks a frame and a mirror in
## x and/or y reaches the other three quadrants; nothing is rotated. Scarab,
## Roaches and Ladybugs ship one heading and a walk cycle, so those are turned
## on the canvas from the angle the art is drawn at. Spiders and the "Bugs
## Motel - No Vacancy" sign are left out, as in the reference: the resources do
## not carry them as whole creatures/props.
##
## Bug Density defaults to Swarm (the module's own slider default); Bug Type
## picks one species or All; "Clear screen first" paints the bugs on black.
## Sprites are drawn centred on their position (the reference's seq.draw
## convention).

const Q: float = PI / 2.0
## name, sequence id, headings, phases, first frame, stride, speed px/s,
## step frames/s, and - for the single-heading strips - the screen angle the
## art is drawn at (0 pointing right, growing clockwise; the scarab and the
## ladybug are drawn head-up, the roach head-left).
const SPECIES: Array = [
	{"name": "jewel", "id": "4000", "headings": 20, "phases": 2, "first": 0, "stride": 2, "speed": 26.0, "step": 9.0},
	{"name": "ants", "id": "6000", "headings": 20, "phases": 2, "first": 0, "stride": 2, "speed": 34.0, "step": 12.0},
	{"name": "flys", "id": "1000", "headings": 5, "phases": 3, "first": 0, "stride": 8, "speed": 96.0, "step": 22.0},
	{"name": "scarab", "id": "2000", "headings": 1, "phases": 24, "first": 0, "stride": 24, "speed": 20.0, "step": 10.0, "facing": -PI / 2.0},
	{"name": "roaches", "id": "3000", "headings": 1, "phases": 9, "first": 0, "stride": 9, "speed": 58.0, "step": 16.0, "facing": PI},
	{"name": "ladybugs", "id": "5000", "headings": 1, "phases": 3, "first": 0, "stride": 3, "speed": 22.0, "step": 8.0, "facing": -PI / 2.0},
]
const DENSITY: Dictionary = {"nest": 3, "colony": 8, "infestation": 18, "swarm": 35, "plague": 70, "new york": 140}
## Radians per second a bug can swing round.
const TURN: float = 1.5
## How often it picks a new direction (seconds scale).
const WANDER: float = 0.9

@export var params: Dictionary = {"density": "swarm", "type": "all", "clear_screen": true}

var _art: AdArt
var _rng := RandomNumberGenerator.new()
## Available kinds: name -> {"spec": Dictionary, "seq": String}.
var _kinds: Dictionary = {}
var _chosen: PackedStringArray = PackedStringArray()
var _count: int = 35
var _clear: bool = true
## Each bug: {"kind", "x", "y", "angle", "want", "next", "phase"}.
var _bugs: Array = []
var _last_size: Vector2 = Vector2.ZERO

func _ready() -> void:
	_rng.seed = 0xB0955
	_art = AdArt.for_module("bugs")
	for sp in SPECIES:
		var spec: Dictionary = sp
		var id := str(spec["id"])
		if _art.has_sequence(id):
			_kinds[str(spec["name"])] = {"spec": spec, "seq": id}
	_set_type(str(params.get("type", "all")))
	var den := str(params.get("density", "swarm")).to_lower()
	if DENSITY.has(den):
		_count = int(DENSITY[den])
	elif den.is_valid_int():
		_count = maxi(0, int(den))
	else:
		_count = int(DENSITY["swarm"])
	_clear = bool(params.get("clear_screen", true))

func _set_type(name: String) -> void:
	name = name.to_lower()
	_chosen = PackedStringArray()
	if name == "all" or not _kinds.has(name):
		for k in _kinds:
			_chosen.append(str(k))
	else:
		_chosen.append(name)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if _clear:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _art == null or _kinds.is_empty():
		return
	if size != _last_size or _bugs.is_empty():
		_last_size = size
		_reset(size)
	_step_bugs(delta, size)
	_draw_bugs()

func _spawn(w: float, h: float) -> Dictionary:
	var name := str(_chosen[_rng.randi_range(0, _chosen.size() - 1)])
	var spec: Dictionary = _kinds[name]["spec"]
	return {
		"kind": name,
		"x": _rng.randf_range(0.0, w),
		"y": _rng.randf_range(0.0, h),
		"angle": _rng.randf() * TAU,
		"want": _rng.randf() * TAU,
		"next": _rng.randf_range(0.0, WANDER * 2.0),
		"phase": _rng.randf() * float(spec["phases"]),
	}

func _reset(size: Vector2) -> void:
	_bugs = []
	if _chosen.is_empty():
		return
	for i in range(_count):
		_bugs.append(_spawn(size.x, size.y))

func _step_bugs(delta: float, size: Vector2) -> void:
	for b in _bugs:
		var spec: Dictionary = _kinds[str(b["kind"])]["spec"]
		b["next"] = float(b["next"]) - delta
		if float(b["next"]) <= 0.0:
			b["want"] = float(b["angle"]) + _rng.randf_range(-1.4, 1.4)
			b["next"] = _rng.randf_range(WANDER * 0.4, WANDER * 2.0)
		var diff: float = fposmod(float(b["want"]) - float(b["angle"]) + PI * 3.0, TAU) - PI
		b["angle"] = float(b["angle"]) + clampf(diff, -TURN * delta, TURN * delta)
		b["x"] = float(b["x"]) + cos(float(b["angle"])) * float(spec["speed"]) * delta
		b["y"] = float(b["y"]) + sin(float(b["angle"])) * float(spec["speed"]) * delta
		b["phase"] = float(b["phase"]) + float(spec["step"]) * delta
		# Off one edge, on at the other, the way they crawl over a desktop.
		var pad: float = _art.seq_size(str(_kinds[str(b["kind"])]["seq"])).x
		if float(b["x"]) < -pad:
			b["x"] = size.x + pad
		elif float(b["x"]) > size.x + pad:
			b["x"] = -pad
		if float(b["y"]) < -pad:
			b["y"] = size.y + pad
		elif float(b["y"]) > size.y + pad:
			b["y"] = -pad

func _draw_bugs() -> void:
	for b in _bugs:
		var kd: Dictionary = _kinds[str(b["kind"])]
		var spec: Dictionary = kd["spec"]
		var seq := str(kd["seq"])
		var phases: int = int(spec["phases"])
		var phase: int = floori(float(b["phase"])) % phases
		if phase < 0:
			phase += phases
		var dx: float = cos(float(b["angle"]))
		var dy: float = sin(float(b["angle"]))
		var x := float(b["x"])
		var y := float(b["y"])
		if int(spec["headings"]) == 1:
			# Turned on the canvas from the angle the art is drawn at.
			var ang: float = float(b["angle"]) - float(spec.get("facing", 0.0))
			var xf := Transform2D(Vector2(cos(ang), sin(ang)), Vector2(-sin(ang), cos(ang)), Vector2(x, y))
			_art.draw_frame_xformed(self, seq, int(spec["first"]) + phase, xf)
		else:
			# The strip runs head-up to head-left; a mirror in x and y reaches
			# the rest. The epsilon keeps a bug walking dead north from
			# mirroring on rounding.
			var t: float = atan2(absf(dx), absf(dy)) / Q
			var index: int = int(spec["first"]) + roundi(t * (int(spec["headings"]) - 1)) * int(spec["stride"]) + phase
			var sx: float = -1.0 if dx > 1e-6 else 1.0
			var sy: float = -1.0 if dy > 1e-6 else 1.0
			var xf2 := Transform2D(Vector2(sx, 0.0), Vector2(0.0, sy), Vector2(x, y))
			_art.draw_frame_xformed(self, seq, index, xf2)
