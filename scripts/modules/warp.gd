extends "res://scripts/module_base.gd"
## Warp — hyperspace star streaks on a 9 s accelerate/decelerate cycle.
## Streak length scales with velocity; stars whiten and stretch at full warp.

const COUNT := 900
const CYCLE := 9.0

var _xy: Array = []    # unit-ish spread in [-1,1]^2
var _z: Array = []     # depth 0.05..1
var _hue: Array = []   # per-star base hue
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 0x0A17E
	_xy.resize(COUNT)
	_z.resize(COUNT)
	_hue.resize(COUNT)
	for i in COUNT:
		_respawn(i, true)


func _respawn(i: int, any_z: bool = false) -> void:
	_xy[i] = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
	_z[i] = _rng.randf_range(0.05, 1.0) if any_z else 1.0
	_hue[i] = _rng.randf_range(0.52, 0.72)


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.005, 0.005, 0.02))
	# Long slow cruise, dramatic peak: smooth 0.3 .. ~3.0 speed envelope.
	var ph: float = fmod(now, CYCLE) / CYCLE
	var w: float = pow(0.5 + 0.5 * sin(TAU * ph - PI * 0.5), 3.0)
	var speed: float = 0.3 + 2.7 * w
	var f: float = size.y * 0.62
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5
	var rect := Rect2(Vector2.ZERO, size)
	var stretch: float = 0.05 + speed * 0.06
	for i in COUNT:
		var z: float = float(_z[i]) - speed * delta * 0.35
		if z <= 0.05:
			_respawn(i)
			continue
		_z[i] = z
		var v: Vector2 = _xy[i]
		var p := Vector2(cx + v.x * f / z, cy + v.y * f / z)
		var z2: float = minf(z + stretch * 0.35, 1.0)
		var pp := Vector2(cx + v.x * f / z2, cy + v.y * f / z2)
		if not rect.has_point(p):
			if z > 0.6:
				_respawn(i)
			continue
		var k: float = 1.0 - z
		var h: float = float(_hue[i])
		var sat: float = 0.55 * (1.0 - 0.7 * w)  # white-hot core at high warp
		var col := Color.from_hsv(h, sat, clampf(0.35 + 0.65 * k + 0.3 * w, 0.0, 1.0),
				clampf(0.25 + 0.75 * k, 0.0, 1.0))
		draw_line(pp, p, col, clampf(0.5 + 2.6 * k, 0.5, 3.2))
