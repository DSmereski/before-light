extends "res://scripts/module_base.gd"
## Modern Art — rectangles and arcs added one at a time onto a slowly fading canvas.

const SPAWN := 0.35
const TTL := 6.0
const MAX_SHAPES := 170

var _shapes: Array[Dictionary] = []
var _next := 0.0
var _hue := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()

func _spawn(now: float) -> void:
	_hue = fmod(_hue + 0.61803398875, 1.0)
	var d := {
		"born": now,
		"kind": _rng.randi_range(0, 1),
		"hue": fmod(_hue + _rng.randf_range(-0.05, 0.05), 1.0),
		"x": _rng.randf(),
		"y": _rng.randf(),
		"w": _rng.randf_range(0.03, 0.3),
		"h": _rng.randf_range(0.03, 0.25),
		"r": _rng.randf_range(0.04, 0.3),
		"a0": _rng.randf() * TAU,
		"span": _rng.randf_range(PI * 0.4, PI * 1.6),
		"sw": _rng.randf_range(1.5, 6.0),
		"fill": 1 if _rng.randf() < 0.45 else 0,
	}
	_shapes.append(d)
	if _shapes.size() > MAX_SHAPES:
		_shapes.pop_front()

func _frame(now: float, _delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03), true)
	var budget := 3
	while now >= _next and budget > 0:
		_spawn(now)
		_next += SPAWN
		budget -= 1
	var u := minf(size.x, size.y)
	var alive: Array[Dictionary] = []
	for s in _shapes:
		var age: float = now - s["born"]
		if age <= TTL:
			alive.append(s)
	_shapes = alive
	for s in _shapes:
		var age2: float = now - s["born"]
		var k := clampf(age2 / TTL, 0.0, 1.0)
		var alpha := clampf(age2 / 0.15, 0.0, 1.0) * pow(1.0 - k, 1.5)
		var col := Color.from_hsv(float(s["hue"]), 0.7, 0.9, alpha)
		if int(s["kind"]) == 0:
			var r := Rect2(Vector2(float(s["x"]) * size.x, float(s["y"]) * size.y),
					Vector2(float(s["w"]) * size.x, float(s["h"]) * size.y))
			if int(s["fill"]) == 1:
				draw_rect(r, Color(col.r, col.g, col.b, alpha * 0.45), true)
			draw_rect(r, col, false, maxf(float(s["sw"]), 1.0))
		else:
			var c := Vector2(float(s["x"]) * size.x, float(s["y"]) * size.y)
			draw_arc(c, float(s["r"]) * u, float(s["a0"]), float(s["a0"]) + float(s["span"]),
					32, col, maxf(float(s["sw"]), 1.0))
