extends "res://scripts/module_base.gd"
## Drunk Lines — wobbling segments drawn between random points, then fading.

const LINES := 10
var _lines: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xD2
	for i in LINES:
		_new_line(true)

func _roll(s: Vector2) -> Dictionary:
	return {"a": Vector2(_rng.randf() * s.x, _rng.randf() * s.y),
		"b": Vector2(_rng.randf() * s.x, _rng.randf() * s.y),
		"t": 0.0, "spd": _rng.randf_range(0.3, 0.9), "hue": _rng.randf(),
		"life": 0.0, "seed": _rng.randf() * 100.0, "len": _rng.randi_range(6, 18)}

func _new_line(anywhere := false) -> void:
	var d := _roll(get_viewport_rect().size)
	if anywhere:
		d["t"] = _rng.randf()
	_lines.append(d)

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03), true)
	for l in _lines:
		l["t"] += delta * l["spd"]
		l["life"] += delta
		var pts := PackedVector2Array()
		var n: int = l["len"]
		for i in n + 1:
			var f := float(i) / float(n)
			var base: Vector2 = l["a"].lerp(l["b"], minf(f, l["t"]))
			var wob := sin(f * 9.0 + l["seed"] + now * 2.5) * 18.0 * sin(minf(f, l["t"]) * PI)
			var dir: Vector2 = (l["b"] - l["a"]).normalized().orthogonal()
			pts.append(base + dir * wob)
		var fade: float = clampf(1.0 - (l["life"] - 2.0), 0.0, 1.0) if l["life"] > 2.0 else 1.0
		var cols := PackedColorArray()
		for i in pts.size():
			cols.append(Color.from_hsv(fmod(l["hue"] + float(i) * 0.02, 1.0), 0.75, 0.95, fade))
		draw_polyline(pts, Color(1, 1, 1, fade), 2.0)
		if l["t"] > 2.6:
			l.merge(_roll(size))
