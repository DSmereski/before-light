extends "res://scripts/module_base.gd"
## Bulge — a magnifying lens wanders the screen enlarging a scrolling checkerboard.

const MAG := 2.3
const BG_DARK := Color(0.13, 0.16, 0.20)
const BG_LIGHT := Color(0.36, 0.42, 0.48)
const GLASS := Color(0.62, 0.82, 1.0, 0.10)
const RIM := Color(0.88, 0.92, 0.96, 0.95)

func _ring(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		pts.append(c + Vector2(cos(TAU * float(k) / float(n)), sin(TAU * float(k) / float(n))) * r)
	return pts

func _clip_convex(subj: PackedVector2Array, clip: PackedVector2Array, ctr: Vector2) -> PackedVector2Array:
	var outp := subj
	for k in clip.size():
		var a: Vector2 = clip[k]
		var b: Vector2 = clip[(k + 1) % clip.size()]
		var nrm: Vector2 = ((a + b) * 0.5 - ctr).normalized()
		var inp := outp
		outp = PackedVector2Array()
		if inp.size() < 3:
			return outp
		for vi in inp.size():
			var p: Vector2 = inp[vi]
			var q: Vector2 = inp[(vi + 1) % inp.size()]
			var dp: float = nrm.dot(p) - nrm.dot(a)
			var dq: float = nrm.dot(q) - nrm.dot(a)
			if dp <= 0.0:
				outp.append(p)
			if (dp < 0.0) != (dq < 0.0):
				var tt: float = dp / (dp - dq)
				outp.append(p.lerp(q, tt))
	return outp

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0 or size.x <= 0.0:
		return
	var cell: float = maxf(size.y / 10.0, 8.0)
	var off := Vector2(fmod(now * 0.06, 1.0) * cell, fmod(now * 0.045, 1.0) * cell)
	draw_rect(Rect2(Vector2.ZERO, size), BG_DARK, true)
	var cols: int = int(size.x / cell) + 2
	var rows: int = int(size.y / cell) + 1
	for i in cols:
		for j in rows:
			var bcol: Color = BG_LIGHT if (i + j) % 2 == 0 else BG_DARK
			draw_rect(Rect2(Vector2(float(i) * cell, float(j) * cell) - off,
				Vector2(cell, cell)), bcol, true)
	var center := Vector2(size.x * (0.5 + 0.36 * sin(now * 0.31)),
		size.y * (0.5 + 0.34 * sin(now * 0.23 + 1.3)))
	var r: float = size.y * 0.16
	var circ := _ring(center, r, 24)
	var cm: float = cell * MAG
	var i0: int = int(floor((center.x - r / MAG + off.x) / cell))
	var i1: int = int(floor((center.x + r / MAG + off.x) / cell))
	var j0: int = int(floor((center.y - r / MAG + off.y) / cell))
	var j1: int = int(floor((center.y + r / MAG + off.y) / cell))
	for i in range(i0, i1 + 1):
		for j in range(j0, j1 + 1):
			var qa := Vector2(float(i) * cell, float(j) * cell)
			var rel := qa - center - off
			var quad := PackedVector2Array([
				center + rel * MAG,
				center + Vector2(rel.x + cell, rel.y) * MAG,
				center + Vector2(rel.x + cell, rel.y + cell) * MAG,
				center + Vector2(rel.x, rel.y + cell) * MAG])
			var qctr: Vector2 = (quad[0] + quad[2]) * 0.5
			if qctr.distance_to(center) > r + cm * 0.72:
				continue
			var clipped := _clip_convex(quad, circ, center)
			if clipped.size() < 3:
				continue
			var mcol: Color = BG_LIGHT if (i + j) % 2 == 0 else BG_DARK
			draw_colored_polygon(clipped, mcol)
	draw_line(center + Vector2(r, r) * 0.707, center + Vector2(r, r) * 1.6,
		Color(0.55, 0.58, 0.62, 0.95), maxf(3.0, r * 0.16))
	draw_colored_polygon(circ, GLASS)
	var closed := circ
	closed.append(circ[0])
	draw_polyline(closed, RIM, maxf(2.0, r * 0.07))
	draw_arc(center, r * 0.6, -2.5, -1.4, 8, Color(1, 1, 1, 0.3), maxf(1.5, r * 0.05))
