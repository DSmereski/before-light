extends "res://scripts/module_base.gd"
## X-Ray Dog — the translucent blue pup with the visible skeleton launches
## after a frisbee in a repeating parabolic loop.

const STAND := [
	Vector2(0.55, -0.02), Vector2(0.32, -0.30), Vector2(0.42, -0.44),
	Vector2(0.18, -0.26), Vector2(-0.05, -0.28), Vector2(-0.28, -0.26),
	Vector2(-0.45, -0.30), Vector2(-0.72, -0.55), Vector2(-0.42, -0.05),
	Vector2(-0.50, 0.18), Vector2(-0.42, 0.42), Vector2(-0.12, 0.10),
	Vector2(0.26, 0.42), Vector2(0.30, 0.16), Vector2(0.36, 0.02),
	Vector2(0.52, 0.10)]
const LEAP := [
	Vector2(0.62, -0.10), Vector2(0.40, -0.34), Vector2(0.50, -0.52),
	Vector2(0.24, -0.30), Vector2(0.00, -0.32), Vector2(-0.26, -0.28),
	Vector2(-0.44, -0.30), Vector2(-0.80, -0.46), Vector2(-0.46, -0.10),
	Vector2(-0.62, 0.05), Vector2(-0.72, 0.18), Vector2(-0.10, 0.02),
	Vector2(0.52, 0.02), Vector2(0.44, 0.10), Vector2(0.40, 0.06),
	Vector2(0.58, 0.06)]
const LOOP_TIME := 4.0

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.04, 0.06, 0.14))
	bg.set_color(1, Color(0.10, 0.08, 0.20))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	draw_circle(Vector2(size.x * 0.82, size.y * 0.18), size.y * 0.06, Color(0.85, 0.86, 0.78, 0.5))
	var u: float = fmod(now, LOOP_TIME) / LOOP_TIME
	var k: float = sin(u * PI)
	var s: float = size.y * 0.17
	var pos := Vector2(lerpf(0.10, 0.90, u) * size.x, 0.80 * size.y - k * 0.42 * size.y)
	# ground shadow shrinks as he rises
	var shd := PackedVector2Array()
	for i in 10:
		var sa: float = float(i) / 10.0 * TAU
		shd.append(Vector2(pos.x + cos(sa) * s * 0.7, 0.80 * size.y + sin(sa) * s * 0.10))
	draw_colored_polygon(shd, Color(0, 0, 0, 0.35 * (1.0 - 0.6 * k)))
	# frisbee riding just ahead of the arc
	var fpos := pos + Vector2(s * 1.5, -s * 0.9 - s * 0.35 * k)
	var spin := now * 6.0
	var fpts := PackedVector2Array()
	for i in 12:
		var fa: float = float(i) / 12.0 * TAU
		fpts.append(fpos + Vector2(cos(fa) * s * 0.45, sin(fa) * s * 0.12))
	draw_colored_polygon(fpts, Color(0.95, 0.35, 0.65, 0.9))
	var fcore := PackedVector2Array()
	for i in 12:
		var ca: float = float(i) / 12.0 * TAU + spin
		fcore.append(fpos + Vector2(cos(ca) * s * 0.22, sin(ca) * s * 0.06))
	draw_colored_polygon(fcore, Color(1.0, 0.75, 0.88, 0.9))
	# translucent body: morph stand pose -> leap pose
	var pts := PackedVector2Array()
	for i in STAND.size():
		var lp: Vector2 = STAND[i].lerp(LEAP[i], k)
		pts.append(pos + lp * s)
	draw_colored_polygon(pts, Color(0.25, 0.55, 1.0, 0.30))
	# skeleton
	var bone := Color(0.85, 0.95, 1.0, 0.9)
	var bw: float = s * 0.035
	draw_polyline(PackedVector2Array([pts[1], pts[3], pts[4], pts[5], pts[6]]), bone, bw)
	var skull_c: Vector2 = (pts[0] + pts[1] + pts[15]) / 3.0
	draw_circle(skull_c, s * 0.15, Color(0.85, 0.95, 1.0, 0.35))
	draw_circle(skull_c + Vector2(s * 0.06, -s * 0.04), s * 0.03, Color(0.05, 0.1, 0.2, 1))
	draw_line(pts[1], pts[3], bone, bw)
	draw_line(pts[15], pts[0], bone, bw * 0.7)
	for i in 4:
		var t: float = float(i + 1) / 5.0
		var sp: Vector2 = pts[3].lerp(pts[6], t)
		var be: Vector2 = pts[14].lerp(pts[11], t)
		draw_line(sp, be, Color(0.85, 0.95, 1.0, 0.55), bw * 0.8)
	draw_polyline(PackedVector2Array([pts[14], pts[13], pts[12]]), bone, bw)
	draw_polyline(PackedVector2Array([pts[8], pts[9], pts[10]]), bone, bw)
	for j in [pts[3], pts[6], pts[13], pts[12], pts[9], pts[10], pts[8], pts[14]]:
		draw_circle(j, s * 0.035, bone)
