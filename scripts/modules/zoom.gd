extends "res://scripts/module_base.gd"
## Zoom — infinite zoom through nested concentric frames. Layers emerge tiny at
## center and grow exponentially outward past the screen edge, then recycle:
## even layers are segmented checkerboard square frames, odd layers are
## segmented rings. Color identity persists as a layer cycles.

const LAYERS := 11
const GROWTH := 1.5          # scale factor between adjacent layers
const SEG_SIDE := 3          # checker segments per square side
const SEG_RING := 14         # ring arc segments
const THICK := 0.16          # frame thickness as fraction of radius
const SPEED := 0.22          # log-space cycles per second


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.05))
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5
	var r_max: float = maxf(size.x, size.y) * 0.75
	var r_min: float = maxf(minf(size.x, size.y) * 0.012, 1.0)
	var ratio: float = r_max / r_min
	var g: float = now * SPEED
	for k in LAYERS:
		var u: float = g + float(k) / float(LAYERS)
		var gen: int = int(floorf(u))
		var f: float = u - floorf(u)
		var r: float = r_min * pow(ratio, f)
		var a: float = clampf(smoothstep(0.0, 0.12, f) * smoothstep(1.0, 0.8, f), 0.0, 1.0)
		if a < 0.01:
			continue
		if absf(fmod(gen, 2.0)) < 0.5:
			_square_frame(Vector2(cx, cy), r, gen, a)
		else:
			_ring(Vector2(cx, cy), r, gen, a)


func _square_frame(c: Vector2, r: float, gen: int, a: float) -> void:
	var w: float = r * THICK
	var ri: float = r - w
	for side in 4:
		var ang: float = side * TAU * 0.25 + PI * 0.25
		var ux := Vector2(cos(ang), sin(ang))
		var vx := Vector2(-ux.y, ux.x)
		for s in SEG_SIDE:
			var t0: float = -1.0 + 2.0 * float(s) / float(SEG_SIDE)
			var t1: float = -1.0 + 2.0 * float(s + 1) / float(SEG_SIDE)
			var dark: bool = int((absi(side * SEG_SIDE + s) + gen) % 2) == 1
			var col: Color = Color(0.95, 0.95, 1.0, a) if dark else Color(0.12, 0.16, 0.42, a)
			var p_out0: Vector2 = c + ux * r + vx * (t0 * r)
			var p_out1: Vector2 = c + ux * r + vx * (t1 * r)
			var p_in1: Vector2 = c + ux * ri + vx * (t1 * ri)
			var p_in0: Vector2 = c + ux * ri + vx * (t0 * ri)
			draw_colored_polygon(PackedVector2Array([p_out0, p_out1, p_in1, p_in0]), col)


func _ring(c: Vector2, r: float, gen: int, a: float) -> void:
	var w: float = r * THICK
	var ri: float = r - w
	for s in SEG_RING:
		var a0: float = TAU * float(s) / float(SEG_RING)
		var a1: float = TAU * float(s + 1) / float(SEG_RING)
		var dark: bool = int((s + gen) % 2) == 1
		var col: Color = Color.from_hsv(fmod(float(s) / float(SEG_RING) + float(gen) * 0.11, 1.0),
				0.75, 0.95, a) if dark else Color(0.08, 0.1, 0.3, a)
		var steps := 2
		var pts := PackedVector2Array()
		for i in steps + 1:
			var tt: float = lerpf(a0, a1, float(i) / float(steps))
			pts.append(c + Vector2(cos(tt), sin(tt)) * r)
		for i in steps + 1:
			var tt2: float = lerpf(a1, a0, float(i) / float(steps))
			pts.append(c + Vector2(cos(tt2), sin(tt2)) * ri)
		draw_colored_polygon(pts, col)
