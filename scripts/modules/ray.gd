extends Node2D
## Ray — a single bright beam sweeping and bending through dark space.

const SEGS := 48
const STARS := 90
var _t := 0.0
var _sz := Vector2.ZERO
var _inited := false
var _stars: Array[Vector2] = []
var _star_ph: Array[float] = []
var _rng := RandomNumberGenerator.new()

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.1)
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	if not _inited:
		_rng.seed = 0x2A7
		_stars.resize(STARS)
		_star_ph.resize(STARS)
		for i in range(STARS):
			_stars[i] = Vector2(_rng.randf(), _rng.randf())
			_star_ph[i] = _rng.randf_range(0.0, TAU)
		_inited = true
	_sz = s
	queue_redraw()

func _beam(origin: Vector2, reach: float, flex_amp: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var base_ang := PI * 0.5 + sin(_t * 0.23) * 1.05
	var dirv := Vector2.from_angle(base_ang)
	var perp := Vector2(-dirv.y, dirv.x)
	for i in range(SEGS + 1):
		var f := float(i) / float(SEGS)
		var wob := sin(_t * 1.4 + f * 7.0) * flex_amp * f \
			+ sin(_t * 2.9 + f * 13.0) * flex_amp * 0.35 * f
		pts.append(origin + dirv * (reach * f) + perp * wob)
	return pts

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.016, 0.016, 0.04), true)
	for i in range(_stars.size()):
		var sp := Vector2(_stars[i].x * _sz.x, _stars[i].y * _sz.y)
		var tw := 0.18 + 0.16 * sin(_t * 2.0 + _star_ph[i])
		draw_circle(sp, 1.2, Color(0.8, 0.85, 1.0, maxf(tw, 0.02)))
	var origin := Vector2(_sz.x * 0.5, _sz.y * 0.03)
	var reach := maxf(origin.distance_to(Vector2(0, _sz.y)), origin.distance_to(Vector2(_sz.x, _sz.y)))
	reach *= 1.02
	var pts := _beam(origin, reach, minf(_sz.x, _sz.y) * 0.06)
	if pts.size() < 2:
		return
	draw_polyline(pts, Color(0.55, 0.80, 1.0, 0.10), 18.0)
	draw_polyline(pts, Color(0.70, 0.88, 1.0, 0.32), 7.0)
	draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.95), 2.5)
	var tip: Vector2 = pts[pts.size() - 1]
	draw_circle(tip, 14.0, Color(0.6, 0.85, 1.0, 0.22))
	draw_circle(tip, 5.0, Color(1.0, 1.0, 1.0, 0.9))
	draw_circle(origin, 16.0, Color(0.6, 0.85, 1.0, 0.18))
	draw_circle(origin, 6.0, Color(1.0, 1.0, 1.0, 0.85))
