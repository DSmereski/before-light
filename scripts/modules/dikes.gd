extends "res://scripts/module_base.gd"
## Dikes -- crack-like pixel patterns that spread outward from random seeds,
## flicker for a while and dissolve away. Paths are stored as unit-square
## fractions and quantized to a grid derived from `size` at draw time.

const MAX_CRACKS := 40
const SPAWN_RATE := 1.6
const LIFE := 6.0
const FADE := 2.0
const STEP_FRAC := 0.012
const STEPS_PER_SEC := 45.0
const MAX_STEPS := 90

var _cracks: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xD1CE
	for i in 3:
		_seed_crack(Vector2(_rng.randf(), _rng.randf()), 0.0)
	_cracks[0]["age"] = 0.4
	_cracks[1]["age"] = 0.8
	_cracks[2]["age"] = 1.2

func _seed_crack(p: Vector2, age0: float) -> void:
	_cracks.append({
		"pts": PackedVector2Array([p]),
		"ang": _rng.randf_range(0.0, TAU),
		"age": age0,
		"hue": _rng.randf(),
	})

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.012, 0.02), true)
	var grow_n: int = mini(_cracks.size(), int(floor(_max_alive())))
	for i in range(grow_n):
		var cr: Dictionary = _cracks[i]
		var age: float = float(cr["age"])
		if age <= LIFE:
			var pts: PackedVector2Array = cr["pts"]
			var add: int = int(floor(float(cr.get("acc", 0.0)) + STEPS_PER_SEC * delta))
			cr["acc"] = float(cr.get("acc", 0.0)) + STEPS_PER_SEC * delta - float(add)
			var ang: float = float(cr["ang"])
			for s_i in range(mini(add, MAX_STEPS - pts.size() + 1)):
				ang += _rng.randf_range(-0.9, 0.9)
				var last: Vector2 = pts[pts.size() - 1]
				var np: Vector2 = last + Vector2(cos(ang), sin(ang)) * STEP_FRAC
				var grown: PackedVector2Array = pts
				grown.append(clampf_x(np))
				pts = grown
			cr["pts"] = pts
			cr["age"] = age + delta
			if pts.size() >= MAX_STEPS:
				cr["age"] = maxf(age + delta, LIFE + 0.01)
		else:
			cr["age"] = age + delta
	# branch: seed short new cracks off older ones
	if _cracks.size() < MAX_CRACKS and _rng.randf() < delta * 0.8:
		var src: Dictionary = _cracks[_rng.randi_range(0, maxi(_cracks.size() - 1, 0))]
		var spts: PackedVector2Array = src["pts"]
		if spts.size() > 4:
			var bp: Vector2 = spts[_rng.randi_range(1, spts.size() - 2)]
			_cracks.append({
				"pts": PackedVector2Array([bp]),
				"ang": _rng.randf_range(0.0, TAU),
				"age": 0.0,
				"hue": float(src["hue"]),
				"acc": 0.0,
			})
	while _cracks.size() > MAX_CRACKS:
		_cracks.pop_front()
	# cull dead
	var keep: Array[Dictionary] = []
	for cr2 in _cracks:
		if float(cr2["age"]) < LIFE + FADE:
			keep.append(cr2)
	_cracks = keep
	# draw
	var gx: float = maxf(size.x / 220.0, 3.0)
	var gy: float = maxf(size.y / 140.0, 3.0)
	for cr3 in _cracks:
		var pts3: PackedVector2Array = cr3["pts"]
		var age3: float = float(cr3["age"])
		var fade: float = 1.0 if age3 < LIFE else clampf(1.0 - (age3 - LIFE) / FADE, 0.0, 1.0)
		var hue3: float = float(cr3["hue"])
		var n3: int = pts3.size()
		if n3 < 2:
			continue
		var polyl := PackedVector2Array()
		for k in range(n3):
			var q := Vector2((floor(pts3[k].x * size.x / gx) + 0.5) * gx,
				(floor(pts3[k].y * size.y / gy) + 0.5) * gy)
			polyl.append(q)
		for ch in range(4):
			var i0: int = int(floor(float(ch) * float(n3 - 1) / 4.0))
			var i1: int = int(floor(float(ch + 1) * float(n3 - 1) / 4.0))
			if i1 <= i0:
				continue
			var sub := polyl.slice(i0, i1 + 1)
			draw_polyline(sub, Color.from_hsv(hue3, 0.5, 0.95, fade * (0.12 + 0.2 * float(ch))), 1.0)
		var headq: Vector2 = polyl[n3 - 1]
		draw_rect(Rect2(headq - Vector2.ONE * gx * 0.5, Vector2(gx, gy)),
			Color(1, 1, 1, fade), true)
		for m in range(1, n3 - 1, 5):
			var flick: float = 0.5 + 0.5 * sin(now * 9.0 + float(m) * 1.7)
			draw_rect(Rect2(polyl[m] - Vector2.ONE * gx * 0.4, Vector2(gx * 0.8, gy * 0.8)),
				Color.from_hsv(hue3, 0.4, 1.0, 0.5 * fade * flick), true)

func _max_alive() -> float:
	return float(MAX_CRACKS)

func clampf_x(v: Vector2) -> Vector2:
	return Vector2(clampf(v.x, 0.0, 1.0), clampf(v.y, 0.0, 1.0))
