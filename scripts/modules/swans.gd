extends "res://scripts/module_base.gd"
## Swans — After Dark 3.2. Gliders along smooth closed Catmull-Rom loops above a
## waterline, each leaving a fading trail and a mirrored reflection below.

const SWAN_COUNT := 5
const TRAIL_LEN := 90
const WP_PER_SWAN := 7
const HORIZON := 0.55  # fraction of viewport height where water starts
const MAX_Y := 0.44    # swans stay above this fraction so reflections stay on water

var _wp: Array = []      # per swan: PackedVector2Array of normalized waypoints
var _phase: Array = []   # current path parameter (0..WP_PER_SWAN)
var _speed: Array = []   # path units per second
var _trail: Array = []   # per swan: PackedVector2Array of screen-space points
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 0x5A17
	_wp.resize(SWAN_COUNT)
	_phase.resize(SWAN_COUNT)
	_speed.resize(SWAN_COUNT)
	_trail.resize(SWAN_COUNT)
	for i in SWAN_COUNT:
		var center := Vector2(_rng.randf_range(0.15, 0.85), _rng.randf_range(0.10, 0.34))
		var rx := _rng.randf_range(0.10, 0.30)
		var ry := _rng.randf_range(0.04, minf(0.12, MAX_Y - center.y))
		var pts := PackedVector2Array()
		for k in WP_PER_SWAN:
			var ang := TAU * float(k) / float(WP_PER_SWAN)
			var jit := Vector2(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.25, 0.25))
			var p := center + Vector2((rx + jit.x * 0.1) * cos(ang), (ry + jit.y * 0.1) * sin(ang))
			p.y = clampf(p.y, 0.05, MAX_Y)
			pts.append(p)
		_wp[i] = pts
		_phase[i] = _rng.randf() * float(WP_PER_SWAN)
		_speed[i] = _rng.randf_range(0.25, 0.55)
		_trail[i] = PackedVector2Array()


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_draw_sky_and_water(size)
	var hy := size.y * HORIZON
	for i in SWAN_COUNT:
		_phase[i] = fmod(float(_phase[i]) + float(_speed[i]) * delta, float(WP_PER_SWAN))
		var pos := _path_pos(_wp[i], float(_phase[i]), size)
		var tr: PackedVector2Array = _trail[i]
		tr.insert(0, pos)
		if tr.size() > TRAIL_LEN:
			tr.remove_at(TRAIL_LEN)
		_draw_reflection(tr, hy, size, now)
	_draw_waterline(hy, size)
	for i in SWAN_COUNT:
		if _trail[i].size() > 0:
			_draw_swan(_trail[i][0], _trail_dir(i), size)


func _trail_dir(i: int) -> float:
	var tr: PackedVector2Array = _trail[i]
	if tr.size() >= 2:
		var d: Vector2 = tr[0] - tr[1]
		if d.length_squared() > 0.0001:
			return d.angle()
	return 0.0


func _draw_sky_and_water(size: Vector2) -> void:
	var bands := 8
	var sh: int = int(bands * HORIZON)
	for b in sh:
		var f := float(b) / float(maxi(sh - 1, 1))
		draw_rect(Rect2(Vector2(0, size.y * float(b) / float(bands)),
				Vector2(size.x, size.y / float(bands) + 1.0)),
				Color(0.05 + 0.25 * f, 0.05 + 0.16 * f, 0.16 + 0.16 * f).lerp(Color(0.95, 0.62, 0.30), pow(f, 3.0)))
	for b in range(sh, bands):
		var f2 := float(b - sh) / float(maxi(bands - sh - 1, 1))
		draw_rect(Rect2(Vector2(0, size.y * float(b) / float(bands)),
				Vector2(size.x, size.y / float(bands) + 1.0)),
				Color(0.06, 0.13, 0.26).lerp(Color(0.01, 0.03, 0.09), f2))


func _draw_waterline(hy: float, size: Vector2) -> void:
	draw_line(Vector2(0, hy), Vector2(size.x, hy), Color(1.0, 0.85, 0.6, 0.35), 2.0)


func _path_pos(pts: PackedVector2Array, u: float, size: Vector2) -> Vector2:
	var n := pts.size()
	if n < 2:
		return Vector2(size.x * 0.5, size.y * 0.25)
	var i := int(floorf(u)) % n
	var t := u - floorf(u)
	var p0: Vector2 = pts[(i - 1 + n) % n]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[(i + 1) % n]
	var p3: Vector2 = pts[(i + 2) % n]
	var cr := _catmull(p0, p1, p2, p3, t)
	return Vector2(cr.x * size.x, cr.y * size.y)


func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t
			+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
			+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _draw_reflection(tr: PackedVector2Array, hy: float, size: Vector2, now: float) -> void:
	if tr.size() < 2:
		return
	for j in range(tr.size() - 1):
		var k := 1.0 - float(j) / float(tr.size())
		var a := 0.22 * k * k
		if a < 0.01:
			continue
		var w1 := _mirror(tr[j], hy, now)
		var w2 := _mirror(tr[j + 1], hy, now)
		draw_line(w1, w2, Color(0.75, 0.85, 1.0, a), 0.5 + 2.0 * k)
	var p0 := _mirror(tr[0], hy, now)
	draw_circle(p0, 6.0, Color(0.8, 0.88, 1.0, 0.16))


func _mirror(p: Vector2, hy: float, now: float) -> Vector2:
	var y := hy + (hy - p.y) * 0.85
	var x := p.x + sin(now * 2.6 + p.y * 0.045) * 3.0
	return Vector2(x, minf(y, get_viewport_rect().size.y - 1.0))


func _draw_swan(pos: Vector2, facing: float, size: Vector2) -> void:
	var r: float = maxf(size.y * 0.012, 4.0)
	draw_set_transform(pos, facing, Vector2.ONE)
	var body := PackedVector2Array([
		Vector2(-2.0, -0.6) * r, Vector2(-1.0, -1.0) * r, Vector2(0.6, -0.9) * r,
		Vector2(1.5, -0.3) * r, Vector2(1.2, 0.6) * r, Vector2(0.0, 1.0) * r,
		Vector2(-1.4, 0.8) * r,
	])
	draw_colored_polygon(body, Color(0.96, 0.96, 0.98))
	draw_circle(Vector2(1.5, -1.2) * r, r * 0.5, Color(0.98, 0.98, 1.0))
	var beak := PackedVector2Array([
		Vector2(1.8, -1.5) * r, Vector2(2.7, -1.15) * r, Vector2(1.8, -0.9) * r,
	])
	draw_colored_polygon(beak, Color(0.95, 0.55, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
