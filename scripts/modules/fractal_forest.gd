extends "res://scripts/module_base.gd"
## Fractal Forest — recursive branching trees grown one branch per frame, then reborn.

const DEPTH := 8
const MAX_SEGS := 511
const RATE := 45.0
const HOLD := 1.6

var _segs: Array[Dictionary] = []
var _p := 0.0
var _hold := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_grow_tree(get_viewport_rect().size)

func _grow_tree(size: Vector2) -> void:
	_segs.clear()
	_p = 0.0
	_hold = 0.0
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var u := minf(size.x, size.y)
	var base := Vector2(_rng.randf_range(0.12, 0.88) * size.x, size.y * 0.98)
	var trunk_ang := -PI / 2.0 + _rng.randf_range(-0.15, 0.15)
	var trunk_len := u * _rng.randf_range(0.16, 0.26)
	var queue: Array[Array] = [[base, trunk_ang, trunk_len, 0]]
	while queue.size() > 0 and _segs.size() < MAX_SEGS:
		var item: Array = queue.pop_front()
		var a: Vector2 = item[0]
		var ang: float = item[1]
		var ln: float = item[2]
		var d: int = item[3]
		var b := a + Vector2(cos(ang), sin(ang)) * ln
		_segs.append({"a": a, "b": b, "d": d})
		if d >= DEPTH:
			continue
		var n := 2 if _rng.randf() < 0.85 else 3
		for k in n:
			var spread := _rng.randf_range(0.35, 0.85)
			var child_ang: float = ang + spread * (float(k) - float(n - 1) * 0.5) \
					+ _rng.randf_range(-0.12, 0.12)
			var child_len: float = ln * _rng.randf_range(0.62, 0.78)
			queue.append([b, child_ang, child_len, d + 1])
			if _segs.size() + queue.size() > MAX_SEGS:
				break

func _frame(_now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.03), true)
	if _segs.is_empty():
		_grow_tree(size)
	var total := float(_segs.size())
	if _p >= total:
		_hold += delta
		if _hold >= HOLD:
			_grow_tree(size)
	else:
		_p += delta * RATE
	var u := minf(size.x, size.y)
	var n := mini(int(_p), _segs.size())
	for i in n:
		var s: Dictionary = _segs[i]
		var a: Vector2 = s["a"]
		var b: Vector2 = s["b"]
		var d: int = s["d"]
		var dt := float(d) / float(DEPTH)
		var col := Color(0.45, 0.3, 0.18).lerp(Color(0.35, 0.9, 0.45), dt * dt)
		draw_line(a, b, col, maxf(lerpf(u * 0.012, u * 0.002, dt), 1.0))
		if d >= DEPTH - 1:
			draw_circle(b, u * 0.005, Color(0.5, 1.0, 0.55, 0.7))
	if n > 0 and n < _segs.size():
		var tip: Dictionary = _segs[n - 1]
		draw_circle(tip["b"], u * 0.007, Color(1.0, 1.0, 0.7, 0.9))
