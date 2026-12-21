extends Node2D
## Satori — zen geometry folding and unfolding in perfect symmetry.

const LAYERS := 7
const SPOKES := 12
const ARC_PTS := 96
var _t := 0.0
var _sz := Vector2.ZERO

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.1)
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	_sz = s
	queue_redraw()

func _poly(c: Vector2, radius: float, sides: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := maxi(sides, 3)
	for i in range(n + 1):
		var a := rot + TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * radius)
	return pts

func _arc(c: Vector2, radius: float, a0: float, a_len: float, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := maxi(steps, 2)
	for i in range(n + 1):
		var a := a0 + a_len * float(i) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * radius)
	return pts

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.039, 0.043, 0.07), true)
	var c := _sz * 0.5
	var r_max := maxf(minf(_sz.x, _sz.y) * 0.42, 4.0)
	for i in range(LAYERS):
		var fold := 0.62 + 0.38 * sin(_t * 0.5 + float(i) * 0.55)
		var rad := r_max * float(i + 1) / float(LAYERS) * fold
		var sides := 3 + i
		var dir := 1.0 if i % 2 == 0 else -1.0
		var rot := _t * 0.15 * dir
		var col := Color.from_hsv(fmod(0.11 + float(i) * 0.10, 1.0), 0.62, 0.85, 0.85)
		draw_polyline(_poly(c, rad, sides, rot), col, 2.0)
		var ghost := Color(col.r, col.g, col.b, 0.30)
		draw_polyline(_poly(c, rad, sides, rot + PI / float(sides)), ghost, 1.0)
	var pulse := 0.25 + 0.2 * sin(_t * 0.7)
	for k in range(SPOKES):
		var sa := TAU * float(k) / float(maxi(SPOKES, 1)) + _t * 0.03
		var dirv := Vector2(cos(sa), sin(sa))
		draw_line(c + dirv * r_max * 0.12, c + dirv * r_max * 0.98,
			Color(0.8, 0.75, 0.6, pulse * 0.5), 1.0)
	var arc_len := PI * (1.25 + 0.6 * sin(_t * 0.35))
	draw_polyline(_arc(c, r_max * 1.06, _t * 0.1, arc_len, ARC_PTS),
		Color(0.86, 0.72, 0.35, 0.5), 3.0)
	var s2 := 0.8 + 0.2 * sin(_t * 1.3)
	draw_circle(c, maxf(r_max * 0.08 * s2, 1.0), Color(0.9, 0.8, 0.5, 0.9))
	draw_polyline(_arc(c, maxf(r_max * 0.13 * s2, 1.0), 0.0, TAU, 32),
		Color(0.9, 0.8, 0.5, 0.4), 2.0)
