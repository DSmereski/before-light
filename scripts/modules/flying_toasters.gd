extends "res://scripts/module_base.gd"
## Flying Toasters — the icon. Procedural chrome toaster + flapping wings,
## flocking rightward across the screen with the occasional ejected toast.

@export var toaster_count := 7
var _birds: Array[Dictionary] = []
var _toast: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xAD
	for i in toaster_count:
		_birds.append({
			"x": _rng.randf_range(-0.5, 1.5) * 1000.0,
			"y": _rng.randf_range(0.15, 0.85) * 1000.0,
			"phase": _rng.randf_range(0.0, TAU),
			"scale": _rng.randf_range(0.7, 1.3),
		})

func _frame(now: float, delta: float, size: Vector2) -> void:
	var sky := Gradient.new()
	sky.set_color(0, Color(0.05, 0.09, 0.18))
	sky.set_color(1, Color(0.16, 0.10, 0.24))
	var gt := GradientTexture2D.new(); gt.gradient = sky; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	for b in _birds:
		b["x"] += delta * size.x * 0.06 * b["scale"]
		if b["x"] > size.x + 120.0:
			b["x"] = -140.0
			b["y"] = _rng.randf_range(0.10, 0.90) * size.y
		var pos := Vector2(fmod(b["x"], size.x + 260.0) - 120.0, b["y"] if b.has("y") else size.y * 0.5)
		pos.y = b["y"] + sin(now * 1.3 + b["phase"]) * 14.0
		_draw_toaster(pos, 46.0 * b["scale"], now, b["phase"])
	# eject toast occasionally
	if _rng.randf() < delta * 1.4:
		_toast.append({"p": Vector2(_rng.randf() * size.x, size.y * 0.5), "v": Vector2(_rng.randf_range(-40, 40), -_rng.randf_range(160, 260)), "t": 0.0})
	var g := size.y * 1.1
	for t in _toast:
		t["t"] += delta
		t["p"] += t["v"] * delta
		t["v"].y += g * delta
		if t["t"] < 2.2:
			draw_rect(Rect2(t["p"], Vector2(14, 10)), Color(0.93, 0.78, 0.45, 1.0 - t["t"] / 2.2), true)
	_toast = _toast.filter(func(t): return t["t"] < 2.2)

func _draw_toaster(c: Vector2, s: float, now: float, phase: float) -> void:
	var body := PackedVector2Array([
		c + Vector2(-0.6, -0.35) * s, c + Vector2(0.6, -0.35) * s,
		c + Vector2(0.72, -0.18) * s, c + Vector2(0.72, 0.3) * s,
		c + Vector2(0.55, 0.45) * s, c + Vector2(-0.55, 0.45) * s,
		c + Vector2(-0.72, 0.3) * s, c + Vector2(-0.72, -0.18) * s])
	draw_colored_polygon(body, Color(0.82, 0.85, 0.9))
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0.28, -0.35) * s, c + Vector2(0.6, -0.35) * s,
		c + Vector2(0.72, -0.18) * s, c + Vector2(0.72, 0.3) * s,
		c + Vector2(0.55, 0.45) * s, c + Vector2(0.3, 0.45) * s]), Color(0.62, 0.66, 0.74))
	draw_rect(Rect2(c + Vector2(-0.42, -0.42) * s, Vector2(s * 0.26, s * 0.1)), Color(0.1, 0.1, 0.12), true)
	draw_rect(Rect2(c + Vector2(0.06, -0.42) * s, Vector2(s * 0.26, s * 0.1)), Color(0.1, 0.1, 0.12), true)
	var flap := sin(now * 11.0 + phase)
	for side in [-1.0, 1.0]:
		var tip := c + Vector2(side * 0.1, -0.45 - 0.5 * absf(flap)) * s + Vector2(side * 0.55 * absf(cos(now * 11.0 + phase)), 0) * s
		var wing := PackedVector2Array([c + Vector2(side * 0.05, -0.3) * s, c + Vector2(side * 0.5, -0.2) * s, tip])
		draw_colored_polygon(wing, Color(0.9, 0.92, 0.95, 0.9))
