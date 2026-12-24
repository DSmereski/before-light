extends "res://scripts/module_base.gd"
## Flying Toasters — the After Dark 4.0 Flying Toasters set (assets/ad/toasters-40,
## the reference named by docs/ref_mapping.json), ported from the vendored sheets.
##
## Its own description: "Flying out of the sun, The smell of toast is in the air.
## When there's a job to be done, The Flying Toaster will be there."
## Original concept by Jack Eastman.
##
## The set is forty winged toaster animations (sheets 22000..22103), from a
## 34 px far one to a 396 px close-up. The original flew them down and to the
## left and let size carry the depth; every toaster here flies one of the
## shipped flap cycles at its native sheet size, and speed follows size the way
## the measured reference port did (46 px/s at the small end, 170 at the large):
## square-root scaling around the 90 px/s mid-size, jittered per toaster.
##
## The earlier version of this module drew the TOAST3.AD sheets instead; the
## reference set for this module is toasters-40, so the fleet is built from its
## index.json now. "Objects" still picks how many fly.

@export var params := {"objects": "squadron"}  # flight | squadron | air wing | swarm | a number

const ART := "toasters-40"
const HEADING := Vector2(-1.0, 0.5)  # down and to the left, in formation
const COUNTS := {"flight": 4, "squadron": 7, "air wing": 10, "swarm": 14}
const DEFAULT_COUNT := 7  # the default and "Squadron" both put up 7
## Sheet playback rate (frames a second) and the measured speed band.
const FPS := 12.0
const MIN_SPEED := 46.0
const MAX_SPEED := 170.0
## The width the ~90 px/s mid-band speed belongs to.
const REF_W := 90.0

var _rng := RandomNumberGenerator.new()
var _art: AdArt
var _pool: Array = []      # one entry per usable sheet: {"seq": String, "w": float}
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


## The fleet straight off the module's index.json: every sheet that ships frames.
func _build_pool() -> void:
	_art = AdArt.for_module(ART)
	_pool = []
	var p := "res://assets/ad/%s/index.json" % ART
	if not FileAccess.file_exists(p):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if typeof(data) != TYPE_DICTIONARY:
		return
	var seqs: Variant = (data as Dictionary).get("sequences", {})
	if typeof(seqs) != TYPE_DICTIONARY:
		return
	for id in seqs:
		var sid := str(id)
		if _art.frame_count(sid) <= 0:
			continue
		var m: Dictionary = (seqs as Dictionary)[sid]
		_pool.append({"seq": sid, "w": maxf(1.0, float(m.get("w", 1)))})
	_pool.sort_custom(func(a, b): return float(a["w"]) < float(b["w"]))


## Depth sets speed: sqrt of the width about the 90 px/s reference, jittered,
## clamped into the measured 46..170 band.
func _speed(w: float) -> float:
	var s: float = 90.0 * sqrt(w / REF_W) * _rng.randf_range(0.9, 1.1)
	return clampf(s, MIN_SPEED, MAX_SPEED)


## One toaster: a sheet, a starting frame, a velocity on the shared heading.
## Fresh starts scatter across the screen or it takes a minute to fill.
func _launch(scattered: bool) -> Dictionary:
	var k: Dictionary = _pool[_rng.randi_range(0, _pool.size() - 1)]
	var seq: String = str(k["seq"])
	var w: float = float(k["w"])
	var h: float = maxf(1.0, float(_art.seq_size(seq).y))
	var v: float = _speed(w)
	var o := {
		"seq": seq,
		"w": w,
		"frame": _rng.randf_range(0.0, float(_art.frame_count(seq))),
		"vx": HEADING.x * v,
		"vy": HEADING.y * v,
		"x": 0.0,
		"y": 0.0,
	}
	if scattered:
		o["x"] = _rng.randf_range(0.0, _size.x)
		o["y"] = _rng.randf_range(0.0, _size.y)
	elif _rng.randf() < _size.y / (_size.x + _size.y):
		o["x"] = _size.x + w * 0.5  # in from the right
		o["y"] = _rng.randf_range(-h, _size.y * 0.75)
	else:
		o["x"] = _rng.randf_range(0.0, _size.x + w)  # in from the top
		o["y"] = -h * 0.5
	return o


func _reset(size: Vector2) -> void:
	_size = size
	_objects = []
	if _pool.is_empty():
		return
	for i in _count:
		_objects.append(_launch(true))
	# Draw the near ones last so they pass in front of the far ones.
	_objects.sort_custom(func(a, b): return float(a["w"]) < float(b["w"]))


func _frame(_now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _art == null or _pool.is_empty():
		return  # artwork missing; nothing to fly
	if size != _size:
		_reset(size)
	if _objects.is_empty():
		return
	for i in _objects.size():
		var o: Dictionary = _objects[i]
		o["x"] = float(o["x"]) + float(o["vx"]) * delta
		o["y"] = float(o["y"]) + float(o["vy"]) * delta
		o["frame"] = float(o["frame"]) + FPS * delta
		var margin: float = float(o["w"]) + 8.0
		if float(o["x"]) < -margin or float(o["y"]) > size.y + margin:
			_objects[i] = _launch(false)
		_art.draw_frame(self, str(o["seq"]), int(o["frame"]), Vector2(float(o["x"]), float(o["y"])))
