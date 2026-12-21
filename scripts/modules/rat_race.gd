extends Node2D
## Rat Race — cartoon mice running endlessly around an oval track.

const MOUSE_COUNT := 5
const TRACK_STEPS := 72
var _t := 0.0
var _sz := Vector2.ZERO
var _inited := false
var _cols: Array[Color] = []

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.1)
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	if not _inited:
		_setup()
		_inited = true
	_sz = s
	queue_redraw()

func _setup() -> void:
	_cols = [
		Color(0.72, 0.72, 0.78), Color(0.62, 0.52, 0.44),
		Color(0.80, 0.76, 0.82), Color(0.55, 0.58, 0.66),
		Color(0.74, 0.60, 0.52),
	]

func _track_pts(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(TRACK_STEPS + 1):
		var a := TAU * float(i) / float(TRACK_STEPS)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _xf(local_off: Vector2, origin: Vector2, ang: float) -> Vector2:
	return origin + local_off.rotated(ang)

func _draw_mouse(p: Vector2, ang: float, col: Color, gait: float, r: float) -> void:
	draw_circle(p, r, col)
	var head := _xf(Vector2(r * 0.9, 0.0), p, ang)
	draw_circle(head, r * 0.62, col.lightened(0.10))
	draw_circle(_xf(Vector2(r * 1.45, 0.0), p, ang), maxf(r * 0.30, 1.0), Color(0.95, 0.75, 0.80))
	draw_circle(_xf(Vector2(r * 1.0, -r * 0.25), p, ang), maxf(r * 0.12, 1.0), Color(0.05, 0.05, 0.08))
	draw_circle(_xf(Vector2(r * 0.55, -r * 0.75), p, ang), r * 0.42, Color(0.93, 0.70, 0.76))
	draw_circle(_xf(Vector2(r * 1.05, -r * 0.60), p, ang), r * 0.34, Color(0.93, 0.70, 0.76))
	var tail := PackedVector2Array()
	for k in range(7):
		var kf := float(k) / 6.0
		tail.append(_xf(Vector2(-r * (1.0 + kf * 2.2), sin(gait * 0.6 + kf * 3.0) * r * 0.5 * kf), p, ang))
	draw_polyline(tail, Color(col.r, col.g, col.b, 0.85), maxf(r * 0.16, 1.0))
	var swing := sin(gait) * r * 0.5
	draw_line(_xf(Vector2(r * 0.5, r * 0.5), p, ang), _xf(Vector2(r * 0.5 + swing, r * 1.2), p, ang), col.darkened(0.3), maxf(r * 0.14, 1.0))
	draw_line(_xf(Vector2(-r * 0.5, r * 0.5), p, ang), _xf(Vector2(-r * 0.5 - swing, r * 1.2), p, ang), col.darkened(0.3), maxf(r * 0.14, 1.0))

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.05, 0.06, 0.10), true)
	var c := _sz * 0.5
	var rx := maxf(_sz.x * 0.36, 20.0)
	var ry := maxf(_sz.y * 0.30, 20.0)
	var hw := maxf(minf(rx, ry) * 0.16, 6.0)
	draw_polyline(_track_pts(c, rx + hw, ry + hw), Color(0.30, 0.32, 0.42), 3.0)
	draw_polyline(_track_pts(c, maxf(rx - hw, 2.0), maxf(ry - hw, 2.0)), Color(0.30, 0.32, 0.42), 3.0)
	var r := clampf(minf(_sz.x, _sz.y) * 0.028, 6.0, 26.0)
	for i in range(MOUSE_COUNT):
		var spd := 0.85 + float(i % 3) * 0.09
		var a := -_t * spd * 0.6 + float(i) * TAU / float(maxi(MOUSE_COUNT, 1))
		var p := c + Vector2(cos(a) * rx, sin(a) * ry)
		var vel := Vector2(rx * sin(a), -ry * cos(a))
		var ang := vel.angle() if vel.length() > 0.001 else 0.0
		_draw_mouse(p, ang, _cols[i % _cols.size()], _t * 9.0 + float(i) * 1.7, r)
