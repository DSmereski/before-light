extends "res://scripts/module_base.gd"
## Lasers -- colored light beams sweep slowly around the screen crossing each
## other. Each beam is drawn as stacked lines for a bloom glow with a moving
## bright node sliding along it. All geometry derives from `size`.

const N_BEAMS := 6

var _beams: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x1A5E
	for i in N_BEAMS:
		_beams.append({
			"a0": _rng.randf_range(0.0, TAU),
			"w": _rng.randf_range(0.05, 0.16) * (1.0 if _rng.randf() > 0.5 else -1.0),
			"px": 0.3 + 0.4 * float(i) / float(maxi(N_BEAMS - 1, 1)),
			"py": 0.2 + 0.6 * _rng.randf(),
			"hue": float(i) / float(N_BEAMS),
			"ph": _rng.randf_range(0.0, TAU),
		})

func _seg_pt(a: Vector2, b: Vector2, t: float) -> Vector2:
	return Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t))

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.008, 0.018), true)
	for bm in _beams:
		var ang: float = float(bm["a0"]) + now * float(bm["w"])
		var org := Vector2(float(bm["px"]) * size.x, float(bm["py"]) * size.y)
		var wob: float = sin(now * 0.23 + float(bm["ph"])) * 0.35
		var dirv := Vector2(cos(ang + wob), sin(ang + wob))
		var ln: float = size.x + size.y
		var pa: Vector2 = org - dirv * ln
		var pb: Vector2 = org + dirv * ln
		var col: Color = Color.from_hsv(float(bm["hue"]), 0.85, 1.0)
		draw_line(pa, pb, Color(col.r, col.g, col.b, 0.07), 26.0)
		draw_line(pa, pb, Color(col.r, col.g, col.b, 0.12), 12.0)
		draw_line(pa, pb, Color(col.r, col.g, col.b, 0.5), 3.5)
		draw_line(pa, pb, Color(1, 1, 1, 0.85), 1.2)
		var tt: float = 0.5 + 0.45 * sin(now * 0.4 + float(bm["ph"]))
		var np: Vector2 = _seg_pt(pa, pb, clampf(tt * 0.9 + 0.05, 0.0, 1.0))
		draw_circle(np, 7.0, Color(col.r, col.g, col.b, 0.25))
		draw_circle(np, 3.0, Color(1, 1, 1, 0.9))
		draw_circle(org, 4.0, Color(col.r, col.g, col.b, 0.5))
