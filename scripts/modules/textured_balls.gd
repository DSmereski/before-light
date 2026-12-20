extends "res://scripts/module_base.gd"
## Textured Balls -- shaded banded spheres drifting across the canvas with a
## specular highlight. Each ball is an offset stack of concentric rings whose
## radii follow a sphere profile, so bands compress toward the rim.

const N_BALLS := 6
const RINGS := 11

var _balls: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xBA11
	for i in N_BALLS:
		_balls.append({
			"f": Vector2(_rng.randf(), _rng.randf()),
			"v": Vector2(_rng.randf_range(-0.035, 0.035), _rng.randf_range(-0.02, 0.02)),
			"rs": _rng.randf_range(0.05, 0.085),
			"hue": _rng.randf(),
			"band": _rng.randf_range(0.06, 0.14),
		})

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.014, 0.03), true)
	var m: float = minf(size.x, size.y)
	for b in _balls:
		var f0: Vector2 = b["f"]
		var nf := Vector2(fmod(f0.x + float(b["v"].x) * delta + 1.0, 1.0),
			fmod(f0.y + float(b["v"].y) * delta + 1.0, 1.0))
		b["f"] = nf
		var pos := Vector2(nf.x * size.x, nf.y * size.y)
		var r: float = m * float(b["rs"]) * (0.9 + 0.1 * sin(now * 0.7 + nf.x * 9.0))
		var hue: float = float(b["hue"])
		var band: float = float(b["band"])
		var light_off := Vector2(-0.33, -0.33) * r
		var center: Vector2 = pos + light_off * 0.35
		for k in range(RINGS, 0, -1):
			var t: float = float(k) / float(RINGS)
			var rr: float = r * sqrt(maxf(1.0 - t * t, 0.0))
			var cp: Vector2 = center + light_off * (1.0 - t) * 0.55
			var lum: float = 0.3 + 0.7 * pow(t, 0.7)
			if int(floor(t / band)) % 2 == 0:
				lum *= 1.0
			else:
				lum *= 0.55
			var col := Color.from_hsv(hue, 0.65, clampf(lum, 0.0, 1.0))
			draw_circle(cp, rr, col)
		draw_circle(center + light_off * 0.55, r * 0.16, Color(1, 1, 1, 0.85))
		draw_arc(pos, r, 0.0, TAU, 40, Color(hue, 0.4, 0.1, 0.35), 1.5)
