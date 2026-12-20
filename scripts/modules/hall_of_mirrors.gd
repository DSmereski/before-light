extends "res://scripts/module_base.gd"
## Hall of Mirrors — each screen cell holds an infinity-mirror tunnel of a morphing star.

const BG := Color(0.03, 0.02, 0.06)
const LAYERS := 5
const SHRINK := 0.62
const FADE := 0.66

func _star_pts(c: Vector2, ro: float, ri: float, spikes: int, rot: float, mir: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for s in spikes * 2:
		var ang: float = rot + PI * float(s) / float(spikes)
		var rad: float = ro if s % 2 == 0 else ri
		var v := Vector2(cos(ang) * rad, sin(ang) * rad)
		if mir:
			v.x = -v.x
		pts.append(c + v)
	return pts

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG, true)
	var cell: float = maxf(size.y / 3.0, 1.0)
	var cols: int = maxi(1, int(ceil(size.x / cell)))
	var rows: int = maxi(1, int(ceil(size.y / cell)))
	var hot := Vector2(size.x * (0.5 + 0.42 * sin(now * 0.23)),
		size.y * (0.5 + 0.42 * sin(now * 0.17 + 1.9)))
	draw_circle(hot, cell * 0.25, Color(1.0, 0.95, 0.8, 0.10))
	draw_circle(hot, cell * 0.05, Color(1.0, 0.98, 0.9, 0.85))
	for i in cols:
		for j in rows:
			var cc := Vector2((float(i) + 0.5) * cell, (float(j) + 0.5) * cell)
			var d: float = cc.distance_to(hot) / maxf(size.y * 0.55, 1.0)
			var bright: float = 0.28 + 0.72 * exp(-d * d * 2.4)
			var fr := Rect2(float(i) * cell, float(j) * cell, cell, cell)
			draw_rect(fr, Color(0.06, 0.05, 0.12, 0.9), true)
			draw_rect(fr, Color(0.30, 0.35, 0.60, clampf(0.35 * bright, 0.0, 1.0)), false, 1.5)
			var hue: float = fmod(now * 0.03 + float(i) * 0.07 + float(j) * 0.13, 1.0)
			var morph: float = 0.30 + 0.16 * sin(now * 0.7 + float(i) * 0.6 + float(j) * 1.1)
			var base_rot: float = now * 0.4 + float(i) * 0.5 + float(j) * 0.3
			for k in LAYERS:
				var rr: float = cell * 0.40 * pow(SHRINK, float(k))
				if rr < 2.0:
					break
				var jit := Vector2(sin(float(k) * 2.1 + now * 0.5 + float(i)),
					cos(float(k) * 1.7 + now * 0.4 + float(j))) * cell * 0.05
				var cen: Vector2 = cc + jit
				var al: float = clampf(bright * pow(FADE, float(k)), 0.0, 1.0)
				draw_colored_polygon(_star_pts(cen, rr, rr * morph, 5,
					base_rot + float(k) * 0.25, k % 2 == 1), Color.from_hsv(hue, 0.75, 1.0, al))
			draw_circle(cc + Vector2(cell * 0.12, -cell * 0.12), cell * 0.015,
				Color(1, 1, 1, 0.4 * bright))
