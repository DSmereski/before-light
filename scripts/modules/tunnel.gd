extends "res://scripts/module_base.gd"
## Tunnel — endless fly-through perspective tunnel. Rings follow a winding
## centerline, twist with depth, and pulse so cross-sections warp non-circular.

const RINGS := 34
const SIDES := 26
const SPACING := 1.0
const TAU_STEP := TAU / float(SIDES)

var _dist: float = 0.0


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03))
	var speed := 3.0 + 0.8 * sin(now * 0.23)
	_dist += speed * delta
	var f: float = size.y * 0.9
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5
	var cam_c := _center(_dist, now)
	# Project all rings first, then draw ring polylines + connecting spokes.
	var pts: Array = []
	var cols: Array = []
	pts.resize(RINGS)
	cols.resize(RINGS)
	for j in RINGS:
		var z_abs: float = floorf(_dist / SPACING) * SPACING + float(j) * SPACING
		var d: float = maxf(z_abs - _dist, 0.06)
		var rc := _center(z_abs, now)
		var twist: float = z_abs * 0.18 + now * 0.4
		var rp := PackedVector2Array()
		for k in SIDES:
			var th: float = float(k) * TAU_STEP + twist
			var rr: float = 1.0 + 0.12 * sin(3.0 * th + z_abs * 0.9 + now * 0.7) \
					+ 0.07 * cos(5.0 * th - z_abs * 0.5)
			var wx: float = (rc.x - cam_c.x) + rr * cos(th)
			var wy: float = (rc.y - cam_c.y) + rr * sin(th)
			rp.append(Vector2(cx + wx * f / d, cy + wy * f / d))
		rp.append(rp[0])  # closed polyline
		var hue: float = fmod(z_abs * 0.06 + now * 0.05, 1.0)
		var a: float = clampf(0.9 * exp(-d * 0.055), 0.05, 0.9)
		pts[j] = rp
		cols[j] = Color.from_hsv(hue, 0.85, 1.0, a)
	for j in RINGS:
		var p: PackedVector2Array = pts[j]
		var c: Color = cols[j]
		var dz: float = maxf(float(j) * SPACING, 0.06)
		draw_polyline(p, c, clampf(6.0 / dz, 0.5, 6.0))
		if j + 1 < RINGS:
			var q: PackedVector2Array = pts[j + 1]
			var k2 := 0
			while k2 < SIDES:
				draw_line(p[k2], q[k2], Color(c.r, c.g, c.b, c.a * 0.45), 0.7)
				k2 += 4
	# Vanishing-point glow at the far end of the centerline.
	var far_c := _center(_dist + float(RINGS) * SPACING, now)
	draw_circle(Vector2(cx + (far_c.x - cam_c.x) * f / float(RINGS),
			cy + (far_c.y - cam_c.y) * f / float(RINGS)), size.y * 0.05,
			Color(0.6, 0.7, 1.0, 0.10))


func _center(z: float, now: float) -> Vector2:
	return Vector2(sin(z * 0.35) * 0.55 + sin(z * 0.13 + 2.1) * 0.30,
			cos(z * 0.27) * 0.45 + sin(z * 0.19 + 0.7) * 0.25)
