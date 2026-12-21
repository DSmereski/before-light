extends "res://scripts/module_base.gd"
## Chameleon — color-shifting lizard on a branch: hue-cycling skin, drifting
## camo spots, orbiting eye turret, curled tail. Fully procedural, seamless.

const SPOTS := 14
const LEAVES := 9
const SPORES := 20

var _rng := RandomNumberGenerator.new()
var _su: Array[float] = []
var _sv: Array[float] = []
var _sr: Array[float] = []
var _sph: Array[float] = []
var _lx: Array[float] = []
var _ly: Array[float] = []
var _lsz: Array[float] = []
var _lrot: Array[float] = []
var _px: Array[float] = []
var _py: Array[float] = []
var _pph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xC4A1
	for i in SPOTS:
		var a := _rng.randf_range(0.0, TAU)
		var rr := sqrt(_rng.randf()) * 0.82
		_su.append(cos(a) * rr)
		_sv.append(sin(a) * rr * 0.75)
		_sr.append(_rng.randf_range(0.09, 0.2))
		_sph.append(_rng.randf_range(0.0, TAU))
	for i in LEAVES:
		_lx.append(_rng.randf_range(0.03, 0.97))
		_ly.append(_rng.randf_range(0.05, 0.6))
		_lsz.append(_rng.randf_range(0.05, 0.13))
		_lrot.append(_rng.randf_range(0.0, TAU))
	for i in SPORES:
		_px.append(_rng.randf())
		_py.append(_rng.randf_range(0.05, 0.95))
		_pph.append(_rng.randf_range(0.0, TAU))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0 or size.x <= 0.0:
		return
	var bg := Gradient.new()
	bg.set_color(0, Color(0.035, 0.11, 0.10))
	bg.set_color(1, Color(0.012, 0.04, 0.05))
	var gt := GradientTexture2D.new()
	gt.gradient = bg
	gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var s: float = size.y * 0.17
	# background leaves — subtle hue drift keeps the whole world camouflaging
	for i in LEAVES:
		var lc := Vector2(_lx[i], _ly[i]) * size
		var lr: float = _lrot[i] + 0.12 * sin(now * 0.25 + i * 1.7)
		var lcol := Color.from_hsv(fposmod(0.34 + 0.07 * sin(now * 0.16 + i), 1.0), 0.55, 0.17, 0.85)
		var lp := PackedVector2Array()
		for k in 17:
			var a := float(k) / 16.0 * TAU
			var lxv := cos(a) * _lsz[i] * size.y
			var lyv := sin(a) * _lsz[i] * size.y * 0.34
			lp.append(lc + Vector2(cos(lr) * lxv - sin(lr) * lyv, sin(lr) * lxv + cos(lr) * lyv))
		draw_colored_polygon(lp, lcol)
	# drifting spores
	for i in SPORES:
		var sp := Vector2(
			(_px[i] + 0.03 * sin(now * 0.22 + _pph[i])) * size.x,
			(_py[i] + 0.04 * cos(now * 0.18 + _pph[i] * 1.3)) * size.y)
		var sa := 0.10 + 0.10 * sin(now * 1.6 + _pph[i] * 2.2)
		draw_circle(sp, maxf(1.4, size.y * 0.0022), Color(0.75, 0.95, 0.8, sa))
	# branch
	var by := size.y * 0.735
	var bpts := PackedVector2Array()
	for k in 25:
		var t := float(k) / 24.0
		bpts.append(Vector2(lerpf(size.x * 0.04, size.x * 0.96, t),
			by + sin(t * PI) * size.y * 0.014 - (t - 0.5) * size.y * 0.02))
	draw_polyline(bpts, Color(0.17, 0.12, 0.08), maxf(3.0, size.y * 0.013))
	# creature anchor
	var foot_y: float = by + size.y * 0.014
	var O := Vector2(size.x * 0.5, foot_y - s * 1.18)
	var rx := s * 1.15
	var ry := s * 0.72
	var h: float = (now * 0.045) - floor(now * 0.045)
	var body_col := Color.from_hsv(h, 0.62, 0.62)
	var dark_col := Color.from_hsv(h, 0.7, 0.34)
	var leg_col := Color.from_hsv(h, 0.65, 0.45)
	# far legs (darker, behind body)
	var shF := O + Vector2(rx * 0.5, ry * 0.4)
	var hipH := O + Vector2(-rx * 0.55, ry * 0.38)
	var footFF := Vector2(O.x + rx * 0.72, foot_y)
	var footFH := Vector2(O.x - rx * 0.78, foot_y)
	draw_polyline(PackedVector2Array([shF + Vector2(s * 0.14, s * 0.06), shF.lerp(footFF, 0.5) + Vector2(s * 0.34, -s * 0.06), footFF]), Color.from_hsv(h, 0.7, 0.28), s * 0.13)
	draw_polyline(PackedVector2Array([hipH + Vector2(-s * 0.12, s * 0.06), hipH.lerp(footFH, 0.5) + Vector2(-s * 0.36, -s * 0.08), footFH]), Color.from_hsv(h, 0.7, 0.28), s * 0.14)
	# curled tail — tapered chain of circles spiraling inward
	var B := O + Vector2(-rx * 0.92, -ry * 0.05)
	var Cc := B + Vector2(-s * 0.45, s * 0.52)
	var r0 := (B - Cc).length()
	var a0 := (B - Cc).angle()
	for k in 30:
		var t := float(k) / 29.0
		var ang := a0 + t * TAU * 1.55
		var rr := lerpf(r0, r0 * 0.16, t)
		draw_circle(Cc + Vector2(cos(ang), sin(ang)) * rr, lerpf(s * 0.17, s * 0.035, t), Color.from_hsv(h, 0.6, 0.5))
	# body
	var bpts2 := PackedVector2Array()
	for k in 26:
		var a := float(k) / 25.0 * TAU
		var bump := 1.0 + 0.16 * maxf(sin(a), 0.0)
		bpts2.append(O + Vector2(cos(a) * rx, sin(a) * ry * bump))
	draw_colored_polygon(bpts2, body_col)
	# belly sheen
	var bel := PackedVector2Array()
	for k in 18:
		var a := float(k) / 17.0 * TAU
		bel.append(O + Vector2(cos(a) * rx * 0.7, ry * 0.42 + sin(a) * ry * 0.4))
	draw_colored_polygon(bel, Color.from_hsv(fposmod(h + 0.06, 1.0), 0.45, 0.85, 0.3))
	# camo spots — drift slowly and shift through complementary hues
	for i in SPOTS:
		var drift := Vector2(sin(now * 0.37 + _sph[i]), cos(now * 0.29 + _sph[i] * 1.7)) * s * 0.05
		var p := O + Vector2(_su[i] * rx, _sv[i] * ry) + drift
		var sh2 := fposmod(h + 0.42 + 0.13 * sin(now * 0.21 + _sph[i]), 1.0)
		draw_circle(p, _sr[i] * s, Color.from_hsv(sh2, 0.8, 0.9, 0.7))
	# dorsal crest spikes
	var spike_col := Color.from_hsv(fposmod(h + 0.5, 1.0), 0.6, 0.78)
	for k in 9:
		var a := lerpf(PI * 1.12, PI * 1.88, float(k) / 8.0)
		var p := O + Vector2(cos(a) * rx, sin(a) * ry)
		var dir := (p - O).normalized()
		var perp := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([p - perp * s * 0.07, p + dir * s * 0.2, p + perp * s * 0.07]), spike_col)
	# head + casque + snout + mouth
	var hc := O + Vector2(rx * 0.98, -ry * 0.42)
	draw_circle(hc, s * 0.52, body_col)
	draw_colored_polygon(PackedVector2Array([hc + Vector2(-s * 0.32, -s * 0.28), hc + Vector2(s * 0.12, -s * 0.9), hc + Vector2(s * 0.46, -s * 0.08)]), body_col)
	draw_colored_polygon(PackedVector2Array([hc + Vector2(s * 0.2, -s * 0.16), hc + Vector2(s * 0.88, s * 0.06), hc + Vector2(s * 0.24, s * 0.3)]), body_col)
	draw_line(hc + Vector2(s * 0.3, s * 0.2), hc + Vector2(s * 0.82, s * 0.12), dark_col, maxf(1.5, s * 0.045))
	# near legs (in front of body) with gripping feet
	draw_polyline(PackedVector2Array([shF, shF.lerp(footFF, 0.5) + Vector2(s * 0.3, -s * 0.1), footFF]), leg_col, s * 0.16)
	draw_polyline(PackedVector2Array([hipH, hipH.lerp(footFH, 0.5) + Vector2(-s * 0.32, -s * 0.12), footFH]), leg_col, s * 0.17)
	draw_circle(footFF + Vector2(s * 0.09, -s * 0.02), s * 0.1, leg_col)
	draw_circle(footFH + Vector2(-s * 0.09, -s * 0.02), s * 0.1, leg_col)
	# eye turret with wandering pupil
	var ec := hc + Vector2(s * 0.18, -s * 0.06)
	draw_circle(ec, s * 0.2, Color.from_hsv(fposmod(h + 0.08, 1.0), 0.4, 0.92))
	var ea := now * 0.7 + sin(now * 1.9) * 1.4 + sin(now * 0.53) * 2.0
	draw_circle(ec + Vector2(cos(ea), sin(ea)) * s * 0.09, s * 0.085, Color(0.05, 0.05, 0.06))