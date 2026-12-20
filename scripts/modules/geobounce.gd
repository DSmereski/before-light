extends "res://scripts/module_base.gd"
## GeoBounce — spinning polygons ricocheting off the edges over a fading canvas.

var _shapes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x6E
	for i in 3:
		_shapes.append({
			"pos": Vector2(_rng.randf(), _rng.randf()) * get_viewport_rect().size,
			"vel": Vector2(_rng.randf_range(-260, 260), _rng.randf_range(-200, 200)),
			"sides": 3 + i * 2, "r": 40.0 + i * 26.0,
			"hue": float(i) / 3.0, "rot": 0.0, "spin": _rng.randf_range(-2.2, 2.2)})

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.015, 0.14), true)
	for s in _shapes:
		var pos: Vector2 = s["pos"] + s["vel"] * delta
		if pos.x < s["r"] or pos.x > size.x - s["r"]:
			s["vel"].x = -s["vel"].x
			pos.x = clampf(pos.x, s["r"], size.x - s["r"])
		if pos.y < s["r"] or pos.y > size.y - s["r"]:
			s["vel"].y = -s["vel"].y
			pos.y = clampf(pos.y, s["r"], size.y - s["r"])
		s["pos"] = pos
		s["rot"] += s["spin"] * delta
		var pts := PackedVector2Array()
		for k in s["sides"] + 1:
			var ang: float = s["rot"] + TAU * float(k) / float(s["sides"])
			pts.append(pos + Vector2(cos(ang), sin(ang)) * s["r"])
		draw_colored_polygon(pts, Color.from_hsv(s["hue"], 0.8, 0.9, 0.85))
		draw_polyline(pts, Color(1, 1, 1, 0.9), 1.5)
