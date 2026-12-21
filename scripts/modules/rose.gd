extends Node2D
## Rose — mathematical rose curves blooming petal by petal as k cycles.

const SAMPLES := 600
const BLOOM_TIME := 5.0
const HOLD_TIME := 2.0
const KS: Array[Vector2] = [
	Vector2(3.0, PI), Vector2(5.0, PI), Vector2(2.0, TAU), Vector2(7.0, PI),
	Vector2(2.5, TAU * 2.0), Vector2(4.0, TAU), Vector2(3.5, TAU * 2.0),
	Vector2(6.0, TAU),
]
var _t := 0.0
var _sz := Vector2.ZERO
var _font: Font = ThemeDB.fallback_font

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.1)
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	_sz = s
	queue_redraw()

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.027, 0.027, 0.05), true)
	var cyc := BLOOM_TIME + HOLD_TIME
	var idx := int(_t / cyc) % KS.size()
	var ph := fmod(_t, cyc)
	var prog := clampf(ph / BLOOM_TIME, 0.0, 1.0)
	var eased := prog * prog * (3.0 - 2.0 * prog)
	var k: float = KS[idx].x
	var span: float = KS[idx].y
	var center := _sz * 0.5
	var r_max := maxf(minf(_sz.x, _sz.y) * 0.42, 2.0)
	var rot := _t * 0.05
	var hue_base := fmod(float(idx) * 0.13, 1.0)
	if eased < 0.005:
		draw_circle(center, 3.0, Color(1, 1, 1, 0.8))
	else:
		var pts := PackedVector2Array()
		for i in range(SAMPLES + 1):
			var f := float(i) / float(SAMPLES)
			var th := span * eased * f
			var rr := r_max * cos(k * th)
			pts.append(center + (Vector2(cos(th), sin(th)) * rr).rotated(rot))
		draw_polyline(pts, Color.from_hsv(hue_base, 0.80, 0.90, 0.16), 8.0)
		for i in range(pts.size() - 1):
			var f2 := float(i) / float(maxi(pts.size() - 1, 1))
			draw_line(pts[i], pts[i + 1],
				Color.from_hsv(fmod(hue_base + f2 * 0.35, 1.0), 0.75, 0.9, 0.85), 1.6)
		draw_circle(center, 3.0, Color(1, 1, 1, 0.8))
	draw_string(_font, Vector2(24, 48), "k = %.2f" % k, HORIZONTAL_ALIGNMENT_LEFT,
		-1, 28, Color(1, 1, 1, 0.55))
