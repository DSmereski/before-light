extends "res://scripts/module_base.gd"
## Bad Dog — the white mutt with the black-ringed eye patrols the bottom
## edge while fresh dirt piles erupt along his path and his tail never stops.

@export var walk_speed := 0.07  # fraction of screen width per second
var _dir: float = 1.0
var _x: float = 0.2
var _next_dig: float = 1.2
var _piles: Array[Dictionary] = []
var _dirt: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xBADBEEF

func _frame(now: float, delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.05, 0.07, 0.13))
	bg.set_color(1, Color(0.13, 0.10, 0.19))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var ground_y: float = size.y * 0.88
	draw_rect(Rect2(Vector2(0, ground_y), Vector2(size.x, size.y - ground_y)), Color(0.11, 0.09, 0.13), true)
	_x += _dir * walk_speed * delta
	if _x > 0.93:
		_dir = -1.0
	elif _x < 0.07:
		_dir = 1.0
	_next_dig -= delta
	if _next_dig <= 0.0:
		_next_dig = _rng.randf_range(1.5, 3.2)
		_piles.append({"x": _x, "t": 0.0})
		for i in 7:
			_dirt.append({
				"p": Vector2(_x, 0.88),
				"v": Vector2(_rng.randf_range(-0.12, 0.12), -_rng.randf_range(0.18, 0.40)),
				"t": 0.0,
				"s": _rng.randf_range(2.0, 5.0),
			})
	for p in _piles:
		var pt: float = p["t"]
		p["t"] = pt + delta
		var px: float = p["x"] * size.x
		var grow: float = minf(pt / 0.35, 1.0)
		var fade: float = 1.0 if pt < 1.0 else clampf(1.0 - (pt - 1.0) / 0.6, 0.0, 1.0)
		var w: float = 48.0 * grow
		var h: float = 16.0 * grow
		draw_colored_polygon(PackedVector2Array([
			Vector2(px - w, ground_y), Vector2(px - w * 0.45, ground_y - h),
			Vector2(px, ground_y - h * 1.45), Vector2(px + w * 0.45, ground_y - h),
			Vector2(px + w, ground_y)]), Color(0.36, 0.25, 0.15, fade))
	for d in _dirt:
		var dt: float = d["t"]
		var pp: Vector2 = d["p"]
		var vv: Vector2 = d["v"]
		d["t"] = dt + delta
		d["p"] = pp + vv * delta
		d["v"] = vv + Vector2(0.0, 0.9 * delta)
		if dt < 1.4:
			draw_circle(pp * size, float(d["s"]), Color(0.45, 0.32, 0.2, 1.0 - dt / 1.4))
	_piles = _piles.filter(func(p): return p["t"] < 1.6)
	_dirt = _dirt.filter(func(d): return d["t"] < 1.4)
	_draw_dog(Vector2(_x * size.x, ground_y), size.y * 0.17, now, _dir)

func _draw_dog(feet: Vector2, s: float, now: float, dir: float) -> void:
	var bob := sin(now * 9.0) * 0.02 * s
	var body_c := feet + Vector2(0.0, -s * 0.55 + bob)
	var wag := sin(now * 9.0)
	var tail_base: Vector2 = body_c + Vector2(-dir * 0.55 * s, -0.12 * s)
	var tail_tip: Vector2 = tail_base + Vector2(-dir * 0.30 * s, -0.55 * s + wag * 0.18 * s)
	draw_line(tail_base, tail_tip, Color(0.92, 0.92, 0.94), s * 0.09)
	for i in 4:
		var lx: float = float([-0.44, -0.24, 0.24, 0.44][i]) * s
		var ph: float = 0.0 if i % 2 == 0 else PI
		var swing: float = sin(now * 9.0 + ph) * 0.13 * s
		draw_line(body_c + Vector2(lx, 0.10 * s), Vector2(body_c.x + lx + swing, feet.y),
			Color(0.85, 0.85, 0.89), s * 0.09)
	draw_colored_polygon(PackedVector2Array([
		body_c + Vector2(-0.62, -0.30) * s, body_c + Vector2(0.62, -0.30) * s,
		body_c + Vector2(0.72, -0.10) * s, body_c + Vector2(0.60, 0.28) * s,
		body_c + Vector2(-0.60, 0.28) * s, body_c + Vector2(-0.72, -0.10) * s]),
		Color(0.93, 0.93, 0.95))
	draw_colored_polygon(PackedVector2Array([
		body_c + Vector2(-0.10, -0.30) * s, body_c + Vector2(0.30, -0.30) * s,
		body_c + Vector2(0.24, 0.10) * s, body_c + Vector2(-0.16, 0.10) * s]),
		Color(0.75, 0.74, 0.80))
	var head_c: Vector2 = body_c + Vector2(dir * 0.78 * s, -0.42 * s)
	draw_colored_polygon(PackedVector2Array([
		head_c + Vector2(-0.30, -0.28) * s, head_c + Vector2(0.30, -0.28) * s,
		head_c + Vector2(0.30, 0.28) * s, head_c + Vector2(-0.30, 0.28) * s]),
		Color(0.93, 0.93, 0.95))
	draw_colored_polygon(PackedVector2Array([
		head_c + Vector2(dir * 0.28, -0.20) * s, head_c + Vector2(dir * 0.62, -0.10) * s,
		head_c + Vector2(dir * 0.62, 0.12) * s, head_c + Vector2(dir * 0.28, 0.20) * s]),
		Color(0.88, 0.88, 0.92))
	draw_circle(head_c + Vector2(dir * 0.60, 0.02) * s, s * 0.06, Color(0.06, 0.06, 0.08))
	var eye_c: Vector2 = head_c + Vector2(dir * 0.12, -0.08) * s
	draw_circle(eye_c, s * 0.16, Color(0.06, 0.06, 0.08))
	draw_circle(eye_c, s * 0.09, Color(1.0, 1.0, 1.0))
	draw_circle(eye_c + Vector2(dir * 0.03, 0.0) * s, s * 0.045, Color(0.05, 0.05, 0.07))
	var ear_swing := sin(now * 9.0) * 0.04 * s
	draw_colored_polygon(PackedVector2Array([
		head_c + Vector2(-0.24, -0.26) * s,
		head_c + Vector2(-0.02, -0.30) * s,
		head_c + Vector2(-0.16 * s + ear_swing, -0.62 * s)]), Color(0.16, 0.15, 0.20))
	draw_line(body_c + Vector2(dir * 0.50, -0.20) * s, body_c + Vector2(dir * 0.50, 0.06) * s,
		Color(0.80, 0.10, 0.15), s * 0.06)
