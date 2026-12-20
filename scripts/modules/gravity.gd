extends "res://scripts/module_base.gd"
## Gravity — a ballistics toy: balls drop, bounce with restitution, leave trails.

const N := 46
var _balls: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x92
	for i in N:
		_balls.append({"p": Vector2(_rng.randf(), _rng.randf()) * get_viewport_rect().size,
			"v": Vector2(_rng.randf_range(-120, 120), _rng.randf_range(-300, 0)),
			"r": _rng.randf_range(3.0, 11.0), "hue": _rng.randf()})

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.015, 0.18), true)
	var g := size.y * 1.35
	for b in _balls:
		b["v"].y += g * delta
		b["p"] += b["v"] * delta
		if b["p"].y > size.y - b["r"]:
			b["p"].y = size.y - b["r"]
			b["v"].y = -absf(b["v"].y) * 0.82
			b["v"].x *= 0.985
		if b["p"].x < b["r"] or b["p"].x > size.x - b["r"]:
			b["p"].x = clampf(b["p"].x, b["r"], size.x - b["r"])
			b["v"].x = -b["v"].x
		draw_circle(b["p"], b["r"], Color.from_hsv(b["hue"], 0.8, 1.0))
