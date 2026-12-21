extends "res://scripts/module_base.gd"
## Flying Toasters Pro — TOAST3.AD (1992), ported from the module itself.
##
## Its own description: "Flying out of the sun, The smell of toast is in the air.
## When there's a job to be done, The Flying Toasters will be there."
## "Objects" determines the number of toasters on the screen.
## Original concept by Jack Eastman. Art by Jarir Maani.
##
## The module draws depth with four sizes of toaster rather than scaling one, and
## everything crosses on the same heading — which is what makes a loose scatter of
## sprites read as a squadron. Speeds and weights below are the measured ones from
## the reference port (checked against the real module under Wine at 1024x768):
## far toasters 46 px/s, toast 90, flapping toasters 90-130, the banked one 170.
## The old version here drew one chrome toaster flying rightward; the original is a
## mixed squadron heading down-left.

@export var params := {"objects": "squadron"}  # flight | squadron | air wing | swarm | a number

const ART := "toast3"
const HEADING := Vector2(-1.0, 0.5)  # down and to the left, in formation
const COUNTS := {"flight": 4, "squadron": 7, "air wing": 10, "swarm": 14}
const DEFAULT_COUNT := 7  # the default and "Squadron" both put up 7

## id, how often it turns up, how fast its wings or tumble runs, and its speed
## across the screen (a range where the capture showed one). 2000 (bacon) is in
## the module but left out: its seven frames are not one animation.
const FLEET := [
	{"seq": "6000", "weight": 1, "fps": 9.0, "speed": Vector2(120.0, 140.0)},
	{"seq": "1000", "weight": 4, "fps": 12.0, "speed": Vector2(90.0, 130.0)},
	{"seq": "1001", "weight": 3, "fps": 12.0, "speed": Vector2(170.0, 170.0)},
	{"seq": "3000", "weight": 5, "fps": 9.0, "speed": Vector2(46.0, 46.0)},
	{"seq": "4000", "weight": 4, "fps": 14.0, "speed": Vector2(90.0, 90.0)},
	{"seq": "7000", "weight": 4, "fps": 2.0, "speed": Vector2(90.0, 90.0)},
]

var _rng := RandomNumberGenerator.new()
var _pool: Array = []      # kinds repeated by weight, so a pick is a weighted pick
var _objects: Array = []
var _count := DEFAULT_COUNT
var _size := Vector2.ZERO


func _ready() -> void:
	_rng.seed = 0x70A570
	_count = _resolve_count()
	_build_pool()


func _resolve_count() -> int:
	var o: Variant = params.get("objects", "squadron")
	if typeof(o) == TYPE_INT or typeof(o) == TYPE_FLOAT:
		return maxi(1, int(o))
	var s := str(o).strip_edges().to_lower()
	if COUNTS.has(s):
		return int(COUNTS[s])
	if s.is_valid_int():
		return maxi(1, s.to_int())
	return DEFAULT_COUNT


func _build_pool() -> void:
	_pool = []
	var art := AdArt.for_module(ART)
	for k in FLEET:
		var seq: String = str(k["seq"])
		if not art.has_sequence(seq):
			continue
		for i in int(k["weight"]):
			_pool.append(k)


func _reset(size: Vector2) -> void:
	_size = size
	_objects = []
	if _pool.is_empty():
		return
	for i in _count:
		_objects.append(_launch(true))
	# Draw the near ones last so they pass in front of the far ones.
	_objects.sort_custom(func(a, b): return float(a["size"]) < float(b["size"]))


## One object: a kind, a starting frame, a velocity on the shared heading, and an
## entry point. Fresh starts scatter across the screen or it takes a minute to fill.
func _launch(scattered: bool) -> Dictionary:
	var k: Dictionary = _pool[_rng.randi_range(0, _pool.size() - 1)]
	var art := AdArt.for_module(ART)
	var seq: String = str(k["seq"])
	var size: float = art.seq_size(seq).x
	var speed: float = _rng.randf_range(float(k["speed"].x), float(k["speed"].y))
	var o := {
		"kind": k,
		"seq": seq,
		"size": size,
		"frame": _rng.randf_range(0.0, float(art.frame_count(seq))),
		"vx": HEADING.x * speed,
		"vy": HEADING.y * speed,
		"x": 0.0,
		"y": 0.0,
	}
	if scattered:
		o["x"] = _rng.randf_range(0.0, _size.x)
		o["y"] = _rng.randf_range(0.0, _size.y)
	elif _rng.randf() < _size.y / (_size.x + _size.y):
		o["x"] = _size.x + size  # in from the right
		o["y"] = _rng.randf_range(-size, _size.y * 0.75)
	else:
		o["x"] = _rng.randf_range(0.0, _size.x + size)  # in from the top
		o["y"] = -size
	return o


func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _pool.is_empty():
		return  # artwork missing; nothing to fly
	if size != _size:
		_reset(size)
	var art := AdArt.for_module(ART)
	for i in _objects.size():
		var o: Dictionary = _objects[i]
		o["x"] = float(o["x"]) + float(o["vx"]) * delta
		o["y"] = float(o["y"]) + float(o["vy"]) * delta
		o["frame"] = float(o["frame"]) + float(o["kind"]["fps"]) * delta
		var margin: float = float(o["size"]) + 8.0
		if float(o["x"]) < -margin or float(o["y"]) > size.y + margin:
			_objects[i] = _launch(false)
		art.draw_frame(self, str(o["seq"]), int(o["frame"]), Vector2(float(o["x"]), float(o["y"])))
