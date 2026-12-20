extends "res://scripts/module_base.gd"
## Classic Starfield — warp through a star field. Ultrawide-safe projection.

const COUNT := 700
@export var speed := 1.6
var _xy: Array[Vector2] = []
var _z: Array[float] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xB4
	_xy.resize(COUNT)
	_z.resize(COUNT)
	for i in COUNT:
		_respawn(i, true)

func _respawn(i: int, any_z := false) -> void:
	_xy[i] = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
	_z[i] = _rng.randf_range(0.05, 1.0) if any_z else 1.0

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.012, 0.035), true)
	var f := size.y * 0.62
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	for i in COUNT:
		_z[i] -= speed * delta * 0.35
		if _z[i] <= 0.04:
			_respawn(i)
			continue
		var p := Vector2(cx + _xy[i].x * f / _z[i], cy + _xy[i].y * f / _z[i])
		if not Rect2(Vector2.ZERO, size).has_point(p):
			_respawn(i)
			continue
		var k := 1.0 - _z[i]
		var r := 0.4 + 3.2 * k * k
		var c := Color(0.78 + 0.22 * k, 0.82 + 0.18 * k, 1.0, 0.25 + 0.75 * k)
		draw_circle(p, r, c)
