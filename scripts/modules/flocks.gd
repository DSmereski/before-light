extends "res://scripts/module_base.gd"
## Port of After Dark's Flocks (FLOCKS.AD), from the reference JS
## (after-dark-ref all/modules/flocks.js, checked against the module under Wine).
##
## It simulates the flocking of birds, or the schooling of fish - Craig
## Reynolds' three rules (separation, alignment, cohesion) implemented, not
## approximated. The seven FLK records lay the DIBs out as base + 400 + n in
## heading blocks of frames apiece; the capture settles that each strip is one
## long loop of a bird wheeling and flapping, played whichever way it flies -
## every kind is drawn that way here.
##
## Checked at defaults (Birds, Spring): 30 birds spread loosely over the whole
## screen, all flying much the same way at ~315 px/s, wrapping round the edges
## - alignment dominates, cohesion is weak and nothing herds them back to the
## middle. Sprites are drawn centred on their position.

## name, base id, headings, frames per heading - straight off the FLK records.
const KINDS: Array = [
	{"name": "birds", "base": 5000, "headings": 6, "frames": 8},
	{"name": "polliwogs", "base": 1000, "headings": 4, "frames": 8},
	{"name": "gnats", "base": 9000, "headings": 2, "frames": 1},
	{"name": "paparazzi", "base": 13000, "headings": 1, "frames": 8},
	{"name": "atoms", "base": 17000, "headings": 8, "frames": 1},
	{"name": "copters", "base": 21000, "headings": 3, "frames": 4},
	{"name": "dots", "base": 25000, "headings": 1, "frames": 1},
]
## The original's Flock Size is a slider; its default put 30 birds up.
const SIZES: Dictionary = {"small": 15, "medium": 30, "large": 60}
## Sprites run from a 4px dot to a 32px gull, so the distances a member cares
## about are set from its own size rather than fixed.
const NEIGHBOUR: float = 6.0
const CROWDING: float = 4.0
## Pixels per second - everyone flies at the same rate.
const SPEED: float = 315.0
## Radians per second it can swing its heading.
const TURN: float = 2.6
## Frames per second, through the whole strip.
const FLAP: float = 15.0
const W_SEPARATE: float = 1.2
const W_ALIGN: float = 1.0
const W_COHERE: float = 0.05

@export var params: Dictionary = {"kind": "birds", "size": "medium"}

var _art: AdArt
var _rng := RandomNumberGenerator.new()
## Available kinds: name -> {"cells": PackedStringArray, "near": float, "crowd": float}.
var _kinds: Dictionary = {}
var _kind_name: String = "birds"
var _size_count: int = 30
## Each bird: {"x", "y", "angle", "frame"}.
var _flock: Array = []
var _last_size: Vector2 = Vector2.ZERO

func _ready() -> void:
	_rng.seed = 0xF10C45
	_art = AdArt.for_module("flocks")
	for k in KINDS:
		var spec: Dictionary = k
		var n: int = int(spec["headings"]) * int(spec["frames"])
		var cells := PackedStringArray()
		var w := 0.0
		var ok := true
		for i in range(n):
			var id := str(int(spec["base"]) + 400 + i)
			var tex := _art.bitmap_texture(id)
			if tex == null:
				ok = false
				break
			cells.append(id)
			if i == 0:
				w = float(tex.get_width())
		if ok and not cells.is_empty():
			_kinds[str(spec["name"])] = {"cells": cells, "near": w * NEIGHBOUR, "crowd": w * CROWDING}
	var want_kind := str(params.get("kind", "birds")).to_lower()
	if _kinds.has(want_kind):
		_kind_name = want_kind
	elif _kinds.has("birds"):
		_kind_name = "birds"
	else:
		for k in _kinds:
			_kind_name = str(k)
			break
	var sz := str(params.get("size", "medium")).to_lower()
	if SIZES.has(sz):
		_size_count = int(SIZES[sz])
	elif sz.is_valid_int():
		_size_count = maxi(1, int(sz))

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _art == null or _kinds.is_empty():
		return
	if size != _last_size or _flock.is_empty():
		_last_size = size
		_reset(size)
	if _flock.is_empty():
		return
	_step_flock(delta, size)
	_draw_flock()

func _reset(size: Vector2) -> void:
	_flock = []
	var cells: PackedStringArray = _kinds[_kind_name]["cells"]
	for i in range(_size_count):
		_flock.append({
			"x": _rng.randf_range(0.0, size.x),
			"y": _rng.randf_range(0.0, size.y),
			"angle": _rng.randf() * TAU,
			"frame": _rng.randf() * float(cells.size()),
		})

func _step_flock(delta: float, size: Vector2) -> void:
	var kd: Dictionary = _kinds[_kind_name]
	var near: float = float(kd["near"])
	var crowd: float = float(kd["crowd"])
	for i in range(_flock.size()):
		var b: Dictionary = _flock[i]
		var sx := 0.0  # separation
		var sy := 0.0
		var ax := 0.0  # alignment
		var ay := 0.0
		var cx := 0.0  # cohesion
		var cy := 0.0
		var seen := 0
		for j in range(_flock.size()):
			if j == i:
				continue
			var o: Dictionary = _flock[j]
			var dx: float = float(o["x"]) - float(b["x"])
			var dy: float = float(o["y"]) - float(b["y"])
			var d: float = sqrt(dx * dx + dy * dy)
			if d > near or d == 0.0:
				continue
			seen += 1
			cx += float(o["x"])
			cy += float(o["y"])
			ax += cos(float(o["angle"]))
			ay += sin(float(o["angle"]))
			if d < crowd:
				sx -= dx / d * (crowd - d) / crowd
				sy -= dy / d * (crowd - d) / crowd
		var wx: float = cos(float(b["angle"]))
		var wy: float = sin(float(b["angle"]))
		if seen > 0:
			wx += sx * W_SEPARATE + (ax / float(seen)) * W_ALIGN
			wy += sy * W_SEPARATE + (ay / float(seen)) * W_ALIGN
			var hx: float = cx / float(seen) - float(b["x"])
			var hy: float = cy / float(seen) - float(b["y"])
			var hd: float = sqrt(hx * hx + hy * hy)
			if hd == 0.0:
				hd = 1.0
			wx += hx / hd * W_COHERE
			wy += hy / hd * W_COHERE
		# Nothing bounces off the edges: what flies off one side comes back on
		# the other, as in the original. Turn towards the wanted heading rather
		# than snapping to it.
		var want: float = atan2(wy, wx)
		var diff: float = fposmod(want - float(b["angle"]) + PI * 3.0, TAU) - PI
		b["angle"] = float(b["angle"]) + clampf(diff, -TURN * delta, TURN * delta)
		b["x"] = float(b["x"]) + cos(float(b["angle"])) * SPEED * delta
		b["y"] = float(b["y"]) + sin(float(b["angle"])) * SPEED * delta
		b["frame"] = float(b["frame"]) + FLAP * delta
		var pad := 30.0
		if float(b["x"]) < -pad:
			b["x"] = size.x + pad
		elif float(b["x"]) > size.x + pad:
			b["x"] = -pad
		if float(b["y"]) < -pad:
			b["y"] = size.y + pad
		elif float(b["y"]) > size.y + pad:
			b["y"] = -pad

func _draw_flock() -> void:
	var cells: PackedStringArray = _kinds[_kind_name]["cells"]
	for b in _flock:
		var ci: int = floori(float(b["frame"])) % cells.size()
		if ci < 0:
			ci += cells.size()
		_art.draw_bitmap(self, cells[ci], Vector2(float(b["x"]), float(b["y"])), false, 1.0, true)
