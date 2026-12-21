extends "res://scripts/module_base.gd"
## Hula Twins — two silhouetted hula girls sway beneath a tropical moon:
## hips lead, grass skirts swing a beat behind, tiki torches flicker.

const BODY := Color(0.055, 0.035, 0.05)
const BODY_SOFT := Color(0.11, 0.065, 0.085)
const GROUND := Color(0.045, 0.03, 0.045)

var _rng := RandomNumberGenerator.new()
var _stars: Array[Vector2] = []
var _star_ph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x48C7
	for i in 70:
		_stars.append(Vector2(_rng.randf(), _rng.randf() * 0.6))
		_star_ph.append(_rng.randf_range(0.0, TAU))

func _sky(size: Vector2) -> void:
	var top := Color(0.05, 0.03, 0.13)
	var mid := Color(0.28, 0.10, 0.22)
	var hor := Color(0.72, 0.30, 0.24)
	var bands := 26
	for i in bands:
		var t: float = float(i) / float(bands - 1)
		var c: Color
		if t < 0.62:
			c = top.lerp(mid, t / 0.62)
		else:
			c = mid.lerp(hor, (t - 0.62) / 0.38)
		draw_rect(Rect2(0.0, size.y * t, size.x, size.y / float(bands) + 1.5), c, true)

func _torch(x: float, ground_y: float, h: float, now: float, ph: float) -> void:
	var top := Vector2(x, ground_y - h)
	draw_line(Vector2(x, ground_y), top, Color(0.13, 0.075, 0.05), maxf(2.0, h * 0.03))
	var fl: float = 0.75 + 0.25 * sin(now * 11.0 + ph) + 0.12 * sin(now * 23.0 + ph * 2.0)
	var fh: float = h * 0.16 * fl
	draw_circle(top + Vector2(0.0, -fh * 0.4), fh * 1.5, Color(1.0, 0.55, 0.15, 0.10))
	draw_colored_polygon(PackedVector2Array([
		top + Vector2(-h * 0.035, 0.0), top + Vector2(h * 0.035, 0.0),
		top + Vector2(sin(now * 9.0 + ph) * h * 0.012, -fh)]), Color(1.0, 0.62, 0.18, 0.9))
	draw_colored_polygon(PackedVector2Array([
		top + Vector2(-h * 0.018, 0.0), top + Vector2(h * 0.018, 0.0),
		top + Vector2(sin(now * 13.0 + ph) * h * 0.008, -fh * 0.55)]), Color(1.0, 0.85, 0.4, 0.95))

func _palm(x: float, ground_y: float, h: float, lean: float) -> void:
	var top := Vector2(x + lean * h * 0.35, ground_y - h)
	var pts := PackedVector2Array()
	for k in 6:
		var t: float = float(k) / 5.0
		pts.append(Vector2(lerp(x, top.x, t), lerp(ground_y, top.y, t * t * 0.4 + t * 0.6)))
	draw_polyline(pts, Color(0.03, 0.02, 0.04), maxf(2.5, h * 0.035))
	for k in 6:
		var a: float = -PI * 0.15 - PI * 0.7 * float(k) / 5.0
		var frond := PackedVector2Array()
		for s in 5:
			var t2: float = float(s) / 4.0
			frond.append(top + Vector2(cos(a), sin(a)) * h * 0.34 * t2 + Vector2(0.0, h * 0.10 * t2 * t2))
		draw_polyline(frond, Color(0.035, 0.028, 0.05), maxf(2.0, h * 0.02))

func _girl(cx: float, base_y: float, h: float, now: float, ph: float, mirror: float) -> void:
	var sway: float = sin(now * 1.5 + ph)
	var bob: float = absf(sin(now * 3.0 + ph)) * h * 0.012
	var hip_x: float = cx + sway * h * 0.075
	var sh_x: float = cx - sway * h * 0.035
	var head_x: float = cx - sway * h * 0.05 + sin(now * 1.5 + ph - 0.7) * h * 0.02
	var hip_y: float = base_y - h * 0.44 - bob
	var sh_y: float = base_y - h * 0.70 - bob
	var head_r: float = h * 0.075
	var head_c := Vector2(head_x, sh_y - head_r * 1.35)
	# legs
	for si in 2:
		var sgn: float = -1.0 if si == 0 else 1.0
		var foot := Vector2(cx + sgn * h * 0.065 + sway * h * 0.02 * sgn, base_y)
		var knee := Vector2(hip_x + sgn * h * 0.045, base_y - h * 0.24 + absf(sway) * h * 0.01)
		draw_polyline(PackedVector2Array([Vector2(hip_x + sgn * h * 0.03, hip_y), knee, foot]), BODY, h * 0.030)
	# grass skirt: flared polygon with strand lines swinging a beat late
	var sk_top: float = h * 0.135
	var sk_bot: float = h * 0.20
	var sk_y0: float = hip_y - h * 0.02
	var sk_y1: float = base_y - h * 0.16
	var lag: float = sin(now * 1.5 + ph - 0.9)
	draw_colored_polygon(PackedVector2Array([
		Vector2(hip_x - sk_top, sk_y0), Vector2(hip_x + sk_top, sk_y0),
		Vector2(hip_x + sk_bot + lag * h * 0.045, sk_y1),
		Vector2(hip_x - sk_bot + lag * h * 0.045, sk_y1)]), BODY)
	for k in 9:
		var u: float = float(k) / 8.0 - 0.5
		var x0: float = hip_x + u * sk_top * 1.9
		var x1: float = hip_x + u * sk_bot * 2.0 + lag * h * 0.05 + sin(now * 3.0 + float(k)) * h * 0.008
		draw_line(Vector2(x0, sk_y0 + h * 0.01), Vector2(x1, sk_y1), BODY_SOFT, maxf(1.0, h * 0.006))
	# torso
	var waist_x: float = lerp(sh_x, hip_x, 0.55)
	draw_colored_polygon(PackedVector2Array([
		Vector2(sh_x - h * 0.055, sh_y), Vector2(sh_x + h * 0.055, sh_y),
		Vector2(waist_x + h * 0.042, hip_y - h * 0.10), Vector2(hip_x + h * 0.062, hip_y),
		Vector2(hip_x - h * 0.062, hip_y), Vector2(waist_x - h * 0.042, hip_y - h * 0.10)]), BODY)
	# arms: hands circle in opposite phase (classic hula motion)
	for si in 2:
		var sgn2: float = -1.0 if si == 0 else 1.0
		var sh := Vector2(sh_x + sgn2 * h * 0.05, sh_y + h * 0.015)
		var cir_ph: float = now * 1.5 + ph + (PI if si == 1 else 0.0)
		var hand: Vector2 = sh + Vector2(sgn2 * h * 0.15, h * 0.05) + Vector2(cos(cir_ph) * h * 0.075, sin(cir_ph) * h * 0.055)
		var elbow: Vector2 = (sh + hand) * 0.5 + Vector2(sgn2 * h * 0.03, h * 0.045)
		draw_polyline(PackedVector2Array([sh, elbow, hand]), BODY, h * 0.024)
	# head, hair bun, flower
	draw_circle(head_c, head_r, BODY)
	draw_circle(head_c + Vector2(-mirror * head_r * 0.75, -head_r * 0.55), head_r * 0.62, BODY)
	var fl := head_c + Vector2(mirror * head_r * 0.55, -head_r * 0.75)
	for k in 5:
		var a: float = TAU * float(k) / 5.0
		draw_circle(fl + Vector2(cos(a), sin(a)) * head_r * 0.16, head_r * 0.13, Color(0.95, 0.55, 0.65))
	draw_circle(fl, head_r * 0.12, Color(1.0, 0.85, 0.4))
	# lei
	for k in 7:
		var u2: float = float(k) / 6.0
		var lp := Vector2(lerp(sh_x - h * 0.05, sh_x + h * 0.05, u2), sh_y + h * 0.035 + sin(u2 * PI) * h * 0.02)
		draw_circle(lp, h * 0.011, Color(1.0, 0.55 + 0.3 * sin(u2 * TAU), 0.3))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_sky(size)
	for i in _stars.size():
		var sp := _stars[i] * Vector2(size.x, size.y * 0.62)
		var a: float = 0.25 + 0.55 * pow(0.5 + 0.5 * sin(now * (1.2 + _star_ph[i] * 0.3) + _star_ph[i] * 7.0), 2.0)
		draw_circle(sp, maxf(1.0, size.y * 0.0016), Color(1.0, 0.95, 0.85, a))
	# moon rising between the twins
	var mc := Vector2(size.x * 0.5, size.y * 0.18)
	var mr: float = size.y * 0.085
	draw_circle(mc, mr * 1.7, Color(1.0, 0.9, 0.7, 0.05))
	draw_circle(mc, mr * 1.25, Color(1.0, 0.9, 0.7, 0.08))
	draw_circle(mc, mr, Color(0.98, 0.93, 0.80))
	draw_circle(mc + Vector2(-mr * 0.3, mr * 0.15), mr * 0.16, Color(0.85, 0.80, 0.70, 0.5))
	draw_circle(mc + Vector2(mr * 0.25, -mr * 0.3), mr * 0.11, Color(0.85, 0.80, 0.70, 0.4))
	# ground
	var gy: float = size.y * 0.86
	draw_rect(Rect2(0.0, gy, size.x, size.y - gy), GROUND, true)
	draw_line(Vector2(0.0, gy), Vector2(size.x, gy), Color(0.55, 0.35, 0.30, 0.35), maxf(1.5, size.y * 0.002))
	# palms framing the edges
	var phh: float = size.y * 0.5
	_palm(size.x * 0.045, gy + size.y * 0.02, phh, 0.8)
	_palm(size.x * 0.955, gy + size.y * 0.02, phh * 1.1, -0.8)
	# torches, then the twins
	var spacing: float = clampf(size.x * 0.13, size.y * 0.30, size.y * 0.62)
	var gh: float = size.y * 0.52
	var base_y: float = gy + size.y * 0.045
	var cx: float = size.x * 0.5
	_torch(cx - spacing - size.y * 0.16, base_y, size.y * 0.30, now, 1.3)
	_torch(cx + spacing + size.y * 0.16, base_y, size.y * 0.30, now, 4.1)
	_girl(cx - spacing, base_y, gh, now, 0.0, 1.0)
	_girl(cx + spacing, base_y, gh, now, PI * 0.66, -1.0)