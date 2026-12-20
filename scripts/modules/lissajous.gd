extends "res://scripts/module_base.gd"
## Lissajous — slowly retuning frequency curves with a rainbow comet trail.

const TRAIL := 500
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _phase := 0.0
@export var a := 3.0
@export var b := 4.0

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.015, 0.02, 0.35), true)
	_phase += delta
	var fa := a + 0.4 * sin(now * 0.11)
	var fb := b + 0.4 * cos(now * 0.09)
	var p := Vector2(
		size.x * (0.5 + 0.46 * sin(fa * _phase)),
		size.y * (0.5 + 0.46 * sin(fb * _phase + PI / 4.0)))
	_pts.append(p)
	_cols.append(Color.from_hsv(fmod(now * 0.07, 1.0), 0.85, 1.0))
	while _pts.size() > TRAIL:
		_pts.remove_at(0)
		_cols.remove_at(0)
	if _pts.size() > 1:
		draw_polyline(_pts, Color(1, 1, 1, 0.9), 2.0, false)
		# per-vertex tint pass via thin overlay
		draw_circle(_pts[_pts.size() - 1], 4.0, Color(1, 1, 1))
